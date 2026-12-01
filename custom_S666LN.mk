#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# PixelOS (Android 17, branch seventeen) product for the itel RS4. Everything ROM-independent --
# and why each line of it is there -- lives in product_common.mk.
include device/itel/S666LN/product_common.mk

# Identity: opt-in, and SUPPLIED by the build recipe: it stages identity/<name>/ to
# vendor/itel/identity/ and exports S666LN_IDENTITY=<name>. The tree default stays itel's.
# (identity_pixel10.mk = the Android 16 values, for the A16 products only.)
ifneq ($(S666LN_IDENTITY),)
ifeq ($(wildcard vendor/itel/identity/identity.mk),)
$(error S666LN_IDENTITY=$(S666LN_IDENTITY), but the recipe did not stage vendor/itel/identity/identity.mk)
endif
include vendor/itel/identity/identity.mk
endif

# PixelOS (vendor/custom = PixelOS's vendor/lineage counterpart)
$(call inherit-product, vendor/custom/config/common_full_phone.mk)

PRODUCT_NAME := custom_S666LN
