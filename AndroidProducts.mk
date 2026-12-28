#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/lineage_S666LN.mk

# cp4a = Synkaeon cnb's release (Android 17 QPR2; vendor/lineage/vars/aosp_target_release)
COMMON_LUNCH_CHOICES := \
    lineage_S666LN-cp4a-userdebug \
    lineage_S666LN-cp4a-user
