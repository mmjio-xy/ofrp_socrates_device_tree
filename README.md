# OrangeFox Recovery Device Tree for Redmi K60 Pro (socrates)

OrangeFox Recovery (R12.0) device tree for Xiaomi Redmi K60 Pro, codename `socrates`.

## Features

- OrangeFox Recovery R12.0 based on Android 12L
- Virtual A/B with dedicated recovery partition
- Full haptics support via direct input force-feedback (qcom-hv-haptics)
- Working touch, ADB, decryption, fastbootd
- Chinese (zh_CN) language support
- KernelSU / KernelSU Next / SukiSU support
- App Manager, bash shell, GNU tools

## Android 17 / AIDL KeyMint 兼容说明

自 Android 13 起 vendor 逐步改用 AIDL KeyMint（`android.hardware.security.keymint`），
Android 17 的 ROM 上已经没有 HIDL keymaster 4.x 服务。如果恢复环境里缺少 KeyMint 服务，
TWRP 的 vold 会阻塞在：

```
AServiceManager_waitForService("android.system.keystore2.IKeystoreService/default")
```

表现为 **刷完恢复后卡在第一屏（splash），但 adb 正常、fastbootd 界面正常**。

本设备树已包含运行 KeyMint 所需的文件：

- `recovery/root/vendor/bin/hw/android.hardware.security.keymint-service-qti`
- `recovery/root/vendor/bin/hw/android.hardware.gatekeeper@1.0-service-qti`
- `recovery/root/system/lib64/android.hardware.security.keymint-V2-ndk.so`
- `recovery/root/system/lib64/android.hardware.security.secureclock-V1-ndk.so`
- `recovery/root/system/lib64/android.hardware.security.sharedsecret-V1-ndk.so`
- `recovery/root/vendor/etc/vintf/manifest/android.hardware.security.keymint-service-qti.xml`

并且 `init.recovery.qcom.rc` 里 **不能** 再用 `/system/bin/true` 覆盖 `keystore2`
（旧写法 "Override keystore2 to prevent crash loop" 会让 `waitForService` 永久阻塞，
正是卡第一屏的直接原因）。keystore2 在 keymint 就绪前可能重启几次，属正常现象。

## Quick Start (Local Build)

### 1. Sync OrangeFox source

```bash
mkdir -p ~/OrangeFox_sync
cd ~/OrangeFox_sync
git clone https://gitlab.com/OrangeFox/sync.git
cd sync
./orangefox_sync.sh --branch 12.1 --path ~/fox_12.1
```

### 2. Apply patches

```bash
# Haptics: Replace AIDL vibrator with direct input-ff
cp patches/events_modified.cpp \
   ~/fox_12.1/bootable/recovery/minuitwrp/events.cpp

# UI: Hide vibration settings (crashes with input-ff)
cp patches/settings_modified.xml \
   ~/fox_12.1/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml
```

### 3. Setup device tree

```bash
mkdir -p ~/fox_12.1/device/xiaomi/socrates
cp -r device/xiaomi/socrates/* ~/fox_12.1/device/xiaomi/socrates/
```

### 4. Build

```bash
cd ~/fox_12.1
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C
source build/envsetup.sh
lunch twrp_socrates-eng
mka recoveryimage -j$(nproc)
```

### 5. Flash

```bash
fastboot flash recovery_a recovery.img
fastboot flash recovery_b recovery.img
fastboot reboot recovery
```

## CI/CD

This repo includes a GitHub Actions workflow (`.github/workflows/build.yml`) that automatically builds OrangeFox on every push. Artifacts include recovery.img and OrangeFox flashable zip.

## Device Info

| | |
|---|---|
| Device | Redmi K60 Pro |
| Codename | socrates |
| SoC | Snapdragon 8 Gen 2 (SM8550) |
| Platform | kalama |
| GPU | Adreno 740 |
| Display | 1440×3200, 120Hz |
| Partition Scheme | Virtual A/B + Recovery |
| Android Base | Android 15 (HyperOS 2.0) |

## Credits

- OrangeFox Recovery Team
- sekaiacg (TWRP reference)
- LineageOS (device tree reference)
- ymdzq (mondrian OFRP reference)
