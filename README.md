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
