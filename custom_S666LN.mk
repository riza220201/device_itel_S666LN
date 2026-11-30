#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# PixelOS (Android 17, branch seventeen) product for the itel RS4. Everything ROM-independent --
# and why each line of it is there -- lives in product_common.mk.
include device/itel/S666LN/product_common.mk

# Identity: opt-in, chosen by the build recipe (S666LN_IDENTITY=pixel10), as for lineage_S666LN.mk;
# the tree default stays itel's.
ifeq ($(S666LN_IDENTITY),pixel10)
include device/itel/S666LN/identity_pixel10.mk
endif

# PixelOS (vendor/custom = PixelOS's vendor/lineage counterpart)
$(call inherit-product, vendor/custom/config/common_full_phone.mk)

PRODUCT_NAME := custom_S666LN
