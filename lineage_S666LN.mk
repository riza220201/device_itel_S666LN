#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Synkaeon (Android 17 QPR2, branch cnb) product for the itel RS4. Everything ROM-independent --
# and why each line of it is there -- lives in product_common.mk. Synkaeon's own repos stay
# untouched: whatever the RS4 needs is in the device, kernel and vendor trees.
include device/itel/S666LN/product_common.mk

# Synkaeon
SYNK_BUILD_TYPE ?= Official

# Camera: our own app instead of Aperture (prebuilts/camera)
PRODUCT_NO_CAMERA := true
PRODUCT_PACKAGES += \
    RizaCamera

# Maintainer name in Settings
PRODUCT_PACKAGES += \
    SettingsOverlayS666LN

# Inherit some common Synkaeon stuff (vendor_synkaeon is checked out at vendor/lineage)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_S666LN

# The stock firmware's own fingerprint (251212V1661, product partition)
PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="sys_tssi_64_armv82_itel-user 13 TP1A.220624.014 974711 release-keys" \
    BuildFingerprint=Itel/S666LN-OP/itel-S666LN:13/TP1A.220624.014/251212V1661:user/release-keys
