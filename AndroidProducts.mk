#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/aicp_S666LN.mk \
    $(LOCAL_DIR)/custom_S666LN.mk \
    $(LOCAL_DIR)/lineage_S666LN.mk

# cp4a = PixelOS seventeen-qpr2's BUILD_ID (CP4A.261205.010; vendor/lineage/vars/aosp_target_release),
# bp4a = lineage-23.2's (BP4A.251205.006, build/make/core/build_id.mk);
# since Android 14 a lunch target is <product>-<release>-<variant>.
COMMON_LUNCH_CHOICES := \
    custom_S666LN-cp4a-userdebug \
    custom_S666LN-cp4a-user \
    aicp_S666LN-bp4a-userdebug \
    aicp_S666LN-bp4a-user \
    lineage_S666LN-bp4a-userdebug \
    lineage_S666LN-bp4a-user
