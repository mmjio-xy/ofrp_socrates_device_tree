#
# Copyright (C) 2024 The OrangeFox Project
#
# SPDX-License-Identifier: Apache-2.0
#
# OrangeFox build vars: see fox_12.1/vendor/recovery/orangefox_build_vars.txt

export TW_DEFAULT_LANGUAGE="zh_CN"
export LC_ALL="C"
export ALLOW_MISSING_DEPENDENCIES=true

echo -e "\x1b[96msocrates: Adding OrangeFox Vars...\x1b[m"

## Build Info
export OF_MAINTAINER=mmjio-xy
export FOX_MAINTAINER_PATCH_VERSION=$(date +%y%m%d)

## Features
export FOX_REPLACE_TOOLBOX_GETPROP=1
export FOX_USE_TAR_BINARY=1
export FOX_USE_LZ4_BINARY=1
export FOX_USE_ZSTD_BINARY=1
export FOX_USE_DATE_BINARY=1
export FOX_USE_BASH_SHELL=1
export FOX_ASH_IS_BASH=1
export FOX_ENABLE_APP_MANAGER=1
export FOX_USE_GREP_BINARY=1
export FOX_USE_XZ_UTILS=1
export OF_ENABLE_LPTOOLS=1

## AB Device Settings
export OF_AB_DEVICE_WITH_RECOVERY_PARTITION=1
export FOX_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
export FOX_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"
export OF_USE_LZ4_COMPRESSION=1

## Decryption & Compatibility
export OF_NO_RELOAD_AFTER_DECRYPTION=1
export OF_NO_TREBLE_COMPATIBILITY_CHECK=1
export FOX_RESET_SETTINGS=disabled
export FOX_DELETE_AROMAFM=1

## Hardware
export OF_USE_GREEN_LED=0

## Display (1440x3200, 20:9 aspect ratio)
export OF_SCREEN_H=2400
export OF_STATUS_H=99
export OF_STATUS_INDENT_LEFT=48
export OF_STATUS_INDENT_RIGHT=48
export OF_HIDE_NOTCH=1
export OF_CLOCK_POS=1
export OF_ALLOW_DISABLE_NAVBAR=0

## Flash/ROM Compatibility
export FOX_BUGGED_AOSP_ARB_WORKAROUND="1546300800"

## Backup
export OF_QUICK_BACKUP_LIST="/boot;/data;"

## Misc
export OF_IGNORE_LOGICAL_MOUNT_ERRORS=1
export FOX_USE_UPDATED_MAGISKBOOT=1
export FOX_PATCH_VBMETA_FLAG=1
export FOX_VIRTUAL_AB_DEVICE=1
export OF_DYNAMIC_FULL_SIZE=9663676416
export OF_UNBIND_SDCARD_F2FS=1
export OF_DEFAULT_TIMEZONE="TAIST-8;TAIDT"
export OF_SUPPORT_VBMETA_AVB2_PATCHING=1
export FOX_ALLOW_EARLY_SETTINGS_LOAD=1
export OF_OPTIONS_LIST_NUM=11
export OF_FORCE_USE_RECOVERY_FSTAB=1
export OF_DEFAULT_KEYMASTER_VERSION=4.1
export FOX_ENABLE_KERNELSU_SUPPORT=1
export FOX_ENABLE_KERNELSU_NEXT_SUPPORT=1
export FOX_ENABLE_SUKISU_SUPPORT=1

# Splash screen: use OrangeFox default orange theme

echo -e "\x1b[96msocrates: OrangeFox Vars done!\x1b[m"
