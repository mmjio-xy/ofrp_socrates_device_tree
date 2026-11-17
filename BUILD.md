# 手动编译指南 / Manual Build Guide

> **本机 WSL 环境已搭建完成**：源码位于 `/home/builduser/fox_12.1`，设备树与补丁已部署，
> 一键脚本 `scripts/wsl_build.sh`，详细说明见 [BUILD_WSL.md](BUILD_WSL.md)。
> 注意：本机 CPU 在编译负载下会出现 MCE 导致 WSL 内核 panic，见该文件第 5 节。

## 环境要求

| 项目 | 最低要求 |
|---|---|
| 操作系统 | Ubuntu 22.04 LTS (推荐) / Debian 11+ |
| CPU | 4 核及以上 |
| 内存 | 16 GB 及以上 |
| 磁盘 | 100 GB 可用空间 |
| 网络 | 稳定的互联网连接（需下载约 50 GB 源码） |

## 第一步：安装依赖

```bash
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  git curl wget unzip zip rsync build-essential clang lld gcc g++ make cmake \
  python3 python3-pip bison flex libncurses-dev libssl-dev libxml2-utils \
  openjdk-11-jdk bc cpio gcc-multilib g++-multilib libc6-dev-i386 \
  lib32ncurses-dev lib32z1-dev liblz4-tool libsdl1.2-dev libwxgtk3.0-gtk3-dev \
  xmlstarlet x11proto-core-dev libgl1-mesa-dev pngcrush schedtool ca-certificates \
  gnupg libreadline-dev libtinfo-dev libtool-bin texinfo pkg-config autoconf automake patch
```

## 第二步：安装 Repo 工具

```bash
mkdir -p ~/bin
curl -sL https://storage.googleapis.com/git-repo-downloads/repo -o ~/bin/repo
chmod a+x ~/bin/repo
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

> **国内用户提示**：如果无法访问 Google，可使用清华镜像：
> ```bash
> curl -sL https://mirrors.tuna.tsinghua.edu.cn/git/git-repo -o ~/bin/repo
> ```

## 第三步：同步 OrangeFox 源码

```bash
mkdir -p ~/OrangeFox_sync
cd ~/OrangeFox_sync
git clone https://gitlab.com/OrangeFox/sync.git
cd sync
./orangefox_sync.sh --branch 12.1 --path ~/fox_12.1
```

> 此步骤需 1-2 小时，下载约 50 GB 数据。

## 第四步：应用设备补丁

```bash
cd /path/to/ofrp_socrates_device_tree   # 本仓库目录

# 1. 替换触觉反馈代码（修复点击卡顿）
cp patches/events_modified.cpp \
   ~/fox_12.1/bootable/recovery/minuitwrp/events.cpp

# 2. 隐藏振动设置入口（避免软重启）
cp patches/settings_modified.xml \
   ~/fox_12.1/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml
```

## 第五步：部署设备树

```bash
mkdir -p ~/fox_12.1/device/xiaomi/socrates
cp -r device/xiaomi/socrates/* ~/fox_12.1/device/xiaomi/socrates/
```

## 第六步：开始编译

```bash
cd ~/fox_12.1
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C
source build/envsetup.sh
lunch twrp_socrates-eng
mka recoveryimage -j$(nproc)
```

> **提示**：`$(nproc)` 使用全部 CPU 核心。如遇内存不足（segfault），可手动指定较小值，如 `-j8`。

编译成功后产物位于：

```
~/fox_12.1/out/target/product/socrates/
├── recovery.img                             # 原始 Recovery 镜像
├── OrangeFox-R12.0_xxxx-Unofficial-socrates.img   # OrangeFox 镜像
└── OrangeFox-R12.0_xxxx-Unofficial-socrates.zip   # 卡刷包
```

## 第七步：刷入设备

### 方法 A：fastboot 直接刷入（推荐）

```bash
# 手机进入 fastboot 模式后：
fastboot flash recovery_a recovery.img
fastboot flash recovery_b recovery.img
fastboot reboot recovery
```

### 方法 B：卡刷包刷入

1. 将 `OrangeFox-*.zip` 复制到手机存储
2. 在已有 TWRP/OrangeFox 中刷入该 zip

## 故障排除

### lunch 找不到 twrp_socrates

确认 `device/xiaomi/socrates/AndroidProducts.mk` 存在且路径正确。

### 编译时 twres 主题文件缺失

运行：
```bash
cp -r bootable/recovery/gui/theme/portrait_hdpi/* \
      device/xiaomi/socrates/recovery/root/twres/
```

### 国内网络问题

同步源码（第三步）超时失败，需配置代理：
```bash
export HTTP_PROXY="http://your-proxy:port"
export HTTPS_PROXY="http://your-proxy:port"
git config --global http.proxy http://your-proxy:port
git config --global https.proxy http://your-proxy:port
```

### 恢复官方 Recovery

如果 OrangeFox 出问题需要恢复：
```bash
# 从 ROM 包中提取官方 recovery.img
fastboot flash recovery_a recovery_stock.img
fastboot flash recovery_b recovery_stock.img
fastboot erase misc        # 清除恢复模式标志
fastboot --set-active=a    # 设置活动槽位
fastboot reboot
```
