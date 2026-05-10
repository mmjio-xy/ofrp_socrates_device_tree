# 补丁说明 / Patches

本目录包含 socrates 设备适配所需的 OrangeFox 源码补丁。这些补丁**不是**可选的——如果不打，Recovery 会出现严重问题。

---

## 补丁清单

| 补丁文件 | 作用 | 必须 |
|---------|------|------|
| `events_modified.cpp` | 修复点击卡顿 | 是 |
| `settings_modified.xml` | 防止振动设置页软重启 | 是 |

---

## 补丁 1：events_modified.cpp — 修复点击按钮卡顿

### 问题

Recovery 中每次点击按钮、切换选项卡都会卡顿 2-3 秒。

### 根因

OrangeFox 点击时调用 `vibrate()` 触发振动，它通过 AIDL binder 同步等待 `android.hardware.vibrator.IVibrator/vibratorfeature` 服务。该服务在 Recovery 环境中不存在，每次等待超时阻塞 UI 线程。

日志特征：
```
Waiting for service 'android.hardware.vibrator.IVibrator/vibratorfeature'...
Service android.hardware.vibrator.IVibrator/vibratorfeature didn't start. Returning NULL
```

### 修复方案

绕过 AIDL binder，直接通过 Linux input force-feedback 接口驱动内核中的 `qcom-hv-haptics` 设备（`/dev/input/event1`），路径从：

```
点击 → vibrate() → AIDL binder → 等待超时 → 卡顿
```

变为：

```
点击 → vibrate() → EVIOCSFF ioctl → /dev/input/qcom-hv-haptics → 立即振动
```

### 适用目标文件

```
bootable/recovery/minuitwrp/events.cpp
```

### 应用方法

```bash
cp patches/events_modified.cpp \
   ~/fox_12.1/bootable/recovery/minuitwrp/events.cpp
```

### 适配其他设备

如果你的设备也有 `qcom-hv-haptics` 或 `qti-haptics` 输入设备，此补丁可以直接使用。运行以下命令确认：

```bash
adb shell getevent -il /dev/input/event* | grep -A5 -i "haptic\|vibra"
```

如果输出包含 `FF:` 行，说明适用。否则需要修改 `qcom_input_ff_open()` 中的设备名称匹配。

**关键修改点**（对应原 `events.cpp`）：

| 行号区域 | 修改内容 |
|---------|---------|
| 文件头部 `#include` 区 | 新增 `#include <dirent.h>`、`<fcntl.h>`、`<linux/input.h>` |
| `vibrate()` 函数之前 | 插入 ~80 行：`qcom_haptics_fd` 静态变量、`qcom_input_ff_open()`、`qcom_input_ff_vibrate()`、`qcom_input_ff_remove_effect()` |
| `vibrate()` 函数内部 | 在 `LEDS_HAPTICS_ACTIVATE_FILE` 分支后，`VIBRATOR_TIMEOUT_FILE` fallback 前，插入 `else if (qcom_input_ff_vibrate(timeout_ms) == 0) { return 0; }` |

### BoardConfig 配合

设备树 `BoardConfig.mk` 中**不要**启用 AIDL haptics：

```makefile
# 不启用 AIDL haptics（input-ff 代替）
# TW_SUPPORT_INPUT_AIDL_HAPTICS := true
# TW_SUPPORT_INPUT_AIDL_HAPTICS_FQNAME := "IVibrator/vibratorfeature"
# TW_SUPPORT_INPUT_AIDL_HAPTICS_FIX_OFF := true
```

也**不要**全局禁用振动：

```makefile
# 不要加这一行，否则所有振动都被编译期去除
# TW_NO_HAPTICS := true
```

---

## 补丁 2：settings_modified.xml — 隐藏振动设置入口

### 问题

OrangeFox 设置 > 振动 页面包含三个滑块（按钮振动/键盘振动/操作振动），拖拽时触发 `Vibrate()`，与 input-ff 代码路径冲突导致 Recovery 软重启。

### 修复方案

将振动设置菜单项用 XML 注释隐藏。点击该设置项不再跳转到 `ext_vibrate` 页面。

### 适用目标文件

```
bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml
```

### 应用方法

```bash
cp patches/settings_modified.xml \
   ~/fox_12.1/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml
```

### 如果源码中的 settings.xml 被更新

如果你的 OrangeFox 源码版本与本补丁的基版不同（settings.xml 有了新改动），**不要直接覆盖整个文件**。找到 `<listitem name="{@vibration_hdr}">` 开头的块（约 5 行），手动将其注释掉：

```xml
<!-- Vibration setting disabled: uses input-ff haptics
<listitem name="{@vibration_hdr}">
    <icon res="bs_btn_set_vibro"/>
    <condition var1="tw_disable_haptics" op="!=" var2="1"/>
    <action function="page">ext_vibrate</action>
</listitem>
-->
```

---

## 代码变更时的补丁重新适配

如果 OrangeFox 上游更新了以下文件，补丁可能冲突：

| 上游文件变更 | 重新适配方法 |
|-------------|------------|
| `events.cpp` 小幅修改 | `diff` 对比新旧 `events_modified.cpp`，手动合并 |
| `events.cpp` 大幅重写 | 在新版 `events.cpp` 中重新插入 `qcom_input_ff_*` 三个函数和 `vibrate()` 中的调用逻辑 |
| `settings.xml` 新增菜单项 | 不用动——只要保留振动项的注释即可 |
| `settings.xml` 布局大改 | 找到 `<listitem name="{@vibration_hdr}">` 块并注释 |

### 判断补丁是否已应用的命令

```bash
# 检查 haptics 补丁
grep -q "qcom_input_ff_vibrate" bootable/recovery/minuitwrp/events.cpp \
  && echo "已打" || echo "未打"

# 检查振动设置补丁
grep -q "Vibration setting disabled" \
  bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml \
  && echo "已打" || echo "未打"
```

---

## 降级方案：禁用全部振动

如果补丁因 OrangeFox 上游代码大改而无法应用，暂时没有其他替代方案时，可以在设备树 `BoardConfig.mk` 中全局禁用振动作为应急措施：

```makefile
# 全局禁用振动（放弃触觉反馈，但消除点击卡顿）
TW_NO_HAPTICS := true
```

**效果**：
- 点击按钮不再卡顿
- 所有振动反馈消失（包括按钮、键盘、操作确认）

**代价**：
- 没有任何触觉反馈

这是一个**临时降级方案**，不建议作为最终配置。如果在后续 OrangeFox 版本中 `events.cpp` 的 `vibrate()` 重构为可扩展架构，可以重新尝试移植 input-ff 方案。
```
