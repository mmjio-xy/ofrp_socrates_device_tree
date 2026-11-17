#!/usr/bin/env bash
# ==========================================================================
# OrangeFox (socrates / Redmi K60 Pro) 一键部署 + 编译脚本
# 在 WSL 的 Ubuntu 发行版中运行（本机发行版注册名为 ubnutu）
#
# 用法：
#   wsl -d ubnutu -- bash /mnt/c/Users/ASUS/Documents/GitHub/ofrp_socrates_device_tree/scripts/wsl_build.sh
#
# 可选环境变量：
#   FOX_SRC     OrangeFox 源码树，默认 ~/fox_12.1
#   REPO_ROOT   本设备树仓库，默认按脚本位置推断
#   JOBS        并行任务数，默认 8（内存 13GB 建议 6~8，CPU 不稳定时降到 2~4）
#   SKIP_BUILD  设为 1 时只部署设备树和补丁，不编译
# ==========================================================================
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
REPO_ROOT=${REPO_ROOT:-$SCRIPT_DIR}
FOX_SRC=${FOX_SRC:-$HOME/fox_12.1}
JOBS=${JOBS:-8}
SKIP_BUILD=${SKIP_BUILD:-0}
DEV_DST="$FOX_SRC/device/xiaomi/socrates"
TEXT_GLOBS=(-o -name '*.mk' -o -name '*.bp' -o -name '*.rc' -o -name '*.xml' -o -name '*.fstab'
            -o -name '*.sh' -o -name '*.txt' -o -name '*.svg' -o -name '*.prop'
            -o -name '*.cpp' -o -name '*.h' -o -name '*.json')

echo "仓库:   $REPO_ROOT"
echo "源码树: $FOX_SRC"
echo "并行:   -j$JOBS"

[ -f "$FOX_SRC/build/envsetup.sh" ] || { echo "错误: $FOX_SRC 不是 OrangeFox 源码树"; exit 1; }

echo "==> [1/4] 部署设备树到 $FOX_SRC/device/xiaomi/socrates"
mkdir -p "$DEV_DST"
rsync -a "$REPO_ROOT/device/xiaomi/socrates/" "$DEV_DST/"

# Windows 检出的 CRLF 会让 .rc/.xml/.mk 解析异常，统一转成 LF
find "$DEV_DST" -type f \("${TEXT_GLOBS[@]}"\) -print0 | xargs -0 -r sed -i 's/\r$//'

echo "==> [2/4] 应用 OrangeFox 源码补丁"
cp "$REPO_ROOT/patches/events_modified.cpp" \
   "$FOX_SRC/bootable/recovery/minuitwrp/events.cpp"
cp "$REPO_ROOT/patches/settings_modified.xml" \
   "$FOX_SRC/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml"

echo "==> [3/4] 校验补丁与关键配置"
grep -q "qcom_input_ff_vibrate" "$FOX_SRC/bootable/recovery/minuitwrp/events.cpp" \
  && echo "    events.cpp: 已打 input-ff 补丁" || { echo "    events.cpp: 补丁缺失"; exit 1; }
grep -q "Vibration setting disabled" \
  "$FOX_SRC/bootable/recovery/gui/theme/portrait_hdpi/pages/settings.xml" \
  && echo "    settings.xml: 已隐藏振动入口" || { echo "    settings.xml: 补丁缺失"; exit 1; }
grep -q "TW_THEME := portrait_hdpi" "$DEV_DST/BoardConfig.mk" \
  && echo "    BoardConfig.mk: TW_THEME 正常" || echo "    BoardConfig.mk: 未找到 TW_THEME"

if [ "$SKIP_BUILD" = "1" ]; then
  echo "==> 已跳过编译（SKIP_BUILD=1）"
  exit 0
fi

echo "==> [4/4] 编译 recoveryimage"
cd "$FOX_SRC"
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C
# shellcheck disable=SC1091
source build/envsetup.sh
lunch twrp_socrates-eng
mka recoveryimage -j"$JOBS"

echo
echo "==> 产物:"
ls -l "$FOX_SRC"/out/target/product/socrates/OrangeFox-*.img \
      "$FOX_SRC"/out/target/product/socrates/OrangeFox-*.zip \
      "$FOX_SRC"/out/target/product/socrates/recovery.img 2>/dev/null || true
