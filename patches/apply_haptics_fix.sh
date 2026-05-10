#!/bin/bash
# Patch AIDL vibrator -> direct input-ff for qcom-hv-haptics
# Target: bootable/recovery/minuitwrp/events.cpp
EVENTS="$1"
if [ ! -f "$EVENTS" ]; then
    echo "Usage: $0 <path/to/events.cpp>"
    exit 1
fi
if grep -q "qcom_input_ff_vibrate" "$EVENTS"; then
    echo "Already patched."
    exit 0
fi
# Add QCOM input-ff haptics implementation before vibrate()
# This is applied by the CI build script using a pre-modified events.cpp
echo "This patch requires the pre-modified events.cpp from the device tree repo."
echo "Use: cp device/xiaomi/socrates/patches/events_modified.cpp <path/to/events.cpp>"
