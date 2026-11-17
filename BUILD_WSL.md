# 本地 WSL 编译环境说明（OrangeFox / socrates）

本文件记录**本机已经搭建完成的编译环境**，以及后续重复编译的方法。
一键脚本见 [`scripts/wsl_build.sh`](scripts/wsl_build.sh)。

> 结论先说：源码、依赖、设备树、补丁**都已就位**；但本机 CPU 在重负载编译时
> 会抛出不可纠正的机器检查异常（MCE）导致 WSL 内核 panic，见文末
> 「已知阻塞：CPU MCE」。硬件侧处理前，完整编译会在几分钟内被中断。

---

## 1. 环境清单

| 项目 | 值 |
|---|---|
| WSL 发行版 | `ubnutu`（注册名拼写如此，命令需写 `wsl -d ubnutu`） |
| 发行版 | Ubuntu 22.04.5 LTS |
| WSL / 内核 | WSL 3.0.3.0，内核 6.18.54.1-microsoft-standard-WSL2 |
| 用户 / HOME | `builduser` / `/home/builduser` |
| CPU / 内存 | 32 线程（Ryzen 9 9955HX）/ 13.2 GB + 4 GB swap |
| 磁盘 | `/` 1 TB，已用约 51 GB，可用约 900 GB |
| OrangeFox 源码 | `/home/builduser/fox_12.1`（约 48 GB，`repo` 分支 `fox_12.1`，基于 android-12.1.0_r4） |
| repo 工具 | `/usr/local/bin/repo`（v2.63，清华镜像） |
| JDK | OpenJDK 11.0.30 |
| Python | 3.10.12（`python`/`python3` 均可用） |
| 设备树 | `/home/builduser/fox_12.1/device/xiaomi/socrates` |
| 编译产物 | `/home/builduser/fox_12.1/out/target/product/socrates/` |

依赖包（BUILD.md 要求的清单）已在镜像中安装完毕，唯一缺失的是可选组件
`ccache`（不影响编译，需要时可 `sudo apt install ccache`）。

---

## 2. 设备树部署（每次改动后重跑）

本仓库（Windows 侧）路径：
`C:\\Users\\ASUS\\Documents\\GitHub\\ofrp_socrates_device_tree`，
在 WSL 中即 `/mnt/c/Users/ASUS/Documents/GitHub/ofrp_socrates_device_tree`。

```bash
# 在 WSL 内部执行（或直接用第 4 节的脚本）
SRC=/mnt/c/Users/ASUS/Documents/GitHub/ofrp_socrates_device_tree/device/xiaomi/socrates
DST=/home/builduser/fox_12.1/device/xiaomi/socrates

rsync -a "$SRC/" "$DST/"

# 关键：Windows 侧文件是 CRLF，必须转成 LF，否则 .rc/.xml/.mk 解析会出错
find "$DST" -type f \\( -name '*.mk' -o -name '*.bp' -o -name '*.rc' -o -name '*.xml' \\
   -o -name '*.fstab' -o -name '*.sh' -o -name '*.txt' -o -name '*.svg' \\
   -o -name '*.prop' -o -name '*.cpp' -o -name '*.h' \\) -print0 | xargs -0 -r sed -i 's/\r$//'
```

## 3. 源码补丁（每次重跑，覆盖式）

```bash
FOX=/home/builduser/fox_12.1
REPO=/mnt/c/Users/ASUS/Documents/GitHub/ofrp_socrates_device_tree

cp "$REPO/patches/events_modified.cpp"      "$FOX/bootable/recovery/minuitwrp/events.cpp"
cp "$REPO/patches/settings_modified.xml"    "$FOX/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml"

# 校验
grep -q qcom_input_ff_vibrate "$FOX/bootable/recovery/minuitwrp/events.cpp" && echo "haptics 已打"
grep -q "Vibration setting disabled" "$FOX/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml" && echo "振动入口已隐藏"
```

## 4. 编译

推荐直接使用脚本（部署 + 打补丁 + 编译一条龙）：

```bash
# Windows 侧 PowerShell / CMD：
wsl -d ubnutu -- bash /mnt/c/Users/ASUS/Documents/GitHub/ofrp_socrates_device_tree/scripts/wsl_build.sh
```

或者手动编译：

```bash
cd /home/builduser/fox_12.1
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C
source build/envsetup.sh
lunch twrp_socrates-eng
mka recoveryimage -j8      # 内存 13 GB：建议 6~8；CPU 不稳定时用 2~4
```

产物：

```
out/target/product/socrates/
├── recovery.img                                   # 原始 recovery
├── OrangeFox-R12.0_<日期>-Unofficial-socrates.img # fastboot 刷入
└── OrangeFox-R12.0_<日期>-Unofficial-socrates.zip # 卡刷包
```

刷入：`fastboot flash recovery_a recovery.img` + `fastboot flash recovery_b recovery.img`。

---

## 5. 已知阻塞：CPU MCE（机器检查异常）

本机在残留产物清理后重新编译时，WSL 内核在**重编译负载下多次 panic**，
7 次全部是同一类硬件错误：

```
mce: [Hardware Error]: CPU 21: Machine Check Exception: 4 Bank 0: b200000080060001
mce: [Hardware Error]: Machine check: Processor Context Corrupt
Kernel panic - not syncing: Fatal local machine check
```

- 崩溃转储：`C:\\Users\\ASUS\\AppData\\Local\\Temp\\wsl-crashes\\kernel-panic-*.txt`
  （12:08、12:16、12:23、12:24、12:25、12:27、12:30 共 7 次）
- 触发点集中在 `mka` 的 soong bootstrap / host 工具编译阶段，`-j12`、`-j6`、
  `-j2 + taskset 4 线程` 均会触发；每次都在 0.5~8 分钟内发生。
- 后果：虚拟机重启、ext4 非正常关机（下次启动 journal 恢复），
  正在写入的产物会出现 0 字节（例如 `out/soong/.bootstrap/bin/soong_build`），
  必须先删除该 0 字节文件再编译，否则会连锁报错
  （`malloc called with no P`、`SIGBUS`、`Soong variable check failed`）。

### 建议排查顺序（由轻到重）

1. **散热/供电**：确认风扇、进风口、硅脂；笔记本插电并使用高性能电源计划。
2. **BIOS / 超频**：恢复默认（关闭 PBO、Curve Optimizer 负偏移、EXPO/XMP 超频），
   再逐项打开定位；这是 Ryzen 平台出现 `Processor Context Corrupt` 最常见的原因。
3. **WSL 版本**：当前 WSL 3.0.3.0 + 6.18 内核较新，可尝试
   `wsl --update --rollback` 回退到稳定版内核后再编译。
4. **降低峰值负载**：`JOBS=2` 或 `taskset -c 0-3`，或把 Windows 电源计划的
   「处理器最大状态」降到 80~90%（降低电压/功耗峰值）。
5. 若本机仍不稳定：仓库自带 GitHub Actions 工作流
   （[`.github/workflows/build.yml`](.github/workflows/build.yml)）会在云端
   用同样的设备树与补丁构建并发布产物，可作为本机构建的替代方案。

> 说明：2026-05-10 的同机产物（`out/target/product/socrates/OrangeFox-R12.0_260510-*`）
> 说明该环境曾经完整编译成功，本次崩溃与设备树/源码改动无关，属于运行环境（硬件/内核）变化。

---

## 6. 设备树与仓库的差异（已知）

WSL 源码树里的设备树来自上一次成功构建的基线，比本仓库多出以下文件
（仓库当前未提交，建议后续补进仓库以保证「仓库即全部」）：

- `bootctrl/`（qcom bootctrl HAL 源码，提供 `bootctrl.kalama` 模块）
- `recovery/root/init.recovery.hlthchrg.rc`、`init.recovery.ldconfig.rc`、
  `init.recovery.logd.rc`、`init.recovery.service.rc`
- `recovery/root/system/etc/ueventd.rc`
- 空目录 `prebuilt/`、`twres/languages/`、`vendor/bin/hw/`

部署脚本采用 `rsync`（不带 `--delete`），因此这些基线文件会被保留。

基线备份：`/home/builduser/socrates_baseline_20261117_120606`（设备树完整副本）。
