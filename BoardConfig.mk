#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Values marked [V] were re-derived from itel stock firmware revision 28
# (build 251212V1661) and/or the live device. Values marked [C] are carried
# forward and still want an independent check.
#

DEVICE_PATH := device/itel/S666LN

# A/B
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    odm_dlkm \
    product \
    system \
    system_ext \
    vbmeta \
    vbmeta_system \
    vbmeta_vendor \
    vendor \
    vendor_boot \
    vendor_dlkm

# Architecture                                                          [V]
# Helio G99: 2x Cortex-A76 @2.2GHz + 6x Cortex-A55 @2.0GHz
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a76
TARGET_CPU_VARIANT_RUNTIME := cortex-a76

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a55
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a55

TARGET_BOARD_SUFFIX := _64
# TARGET_USES_64_BIT_BINDER: removed on lineage-23.2 -- deprecated, 64-bit binder is the default.

# Bootloader                                                            [V]
# A ROM product makefile may present another board (aicp_S666LN.mk: frankel). It only
# names the board -- ro.product.board and android-info.txt; HALs select by
# ro.board.platform (mt6789, unchanged). The six stock libraries that read
# ro.product.board are all the embedded cpuinfo chipset decoder, which recognises
# neither s666ln nor frankel and falls back to ro.board.platform.
TARGET_BOOTLOADER_BOARD_NAME := $(or $(S666LN_BOARD_NAME),s666ln)
TARGET_NO_BOOTLOADER := true
TARGET_BOARD_PLATFORM := mt6789

# Kernel — GKI. This device ships the IMPORTED v9 kernel image (see
# device/itel/S666LN-kernel); with no import, the generic GKI kernel is built
# from source instead (the selection is below the KMI gate inputs).      [V]
BOARD_USES_GENERIC_KERNEL_IMAGE := true
BOARD_KERNEL_IMAGE_NAME := Image.gz
BOARD_RAMDISK_USE_LZ4 := true
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096

# Stock boot.img ships an EMPTY cmdline; the one boot parameter lives in
# vendor_boot's cmdline field, and vendor_boot's bootconfig section is zero
# bytes. That is also what the build does with this variable at header v4 —
# BOARD_KERNEL_CMDLINE is passed as --vendor_cmdline, not into boot.img — so
# setting it here reproduces stock. Everything else the kernel sees
# (androidboot.hardware=mt6789 &c.) is appended by the MediaTek LK at boot,
# not stored in any image we build.
#
# NOT reproduced from the old tree: androidboot.selinux=permissive (this tree
# runs enforcing) and sysctl.kernel.sched_pelt_multiplier=4 (absent from stock
# revision 28; it is a kernel/ROM tuning choice, not a device fact).   [V]
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2

# Offsets                                                               [V]
# Read back from the stock vendor_boot header (v4, page 4096):
#   kernel_addr  0x40000000 = base + kernel_offset
#   ramdisk_addr 0x66f00000 = base + ramdisk_offset
#   tags_addr    0x47c80000 = base + tags_offset
#   dtb_addr     0x47c80000 = base + dtb_offset
# All four reconstruct exactly from the values below.
BOARD_KERNEL_BASE := 0x3fff8000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x26f08000
BOARD_KERNEL_TAGS_OFFSET := 0x07c88000
BOARD_DTB_OFFSET := 0x07c88000

BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS += --base $(BOARD_KERNEL_BASE)
BOARD_MKBOOTIMG_ARGS += --kernel_offset $(BOARD_KERNEL_OFFSET)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --dtb_offset $(BOARD_DTB_OFFSET)
BOARD_MKBOOTIMG_ARGS += --pagesize $(BOARD_KERNEL_PAGESIZE)

# Kernel — 6.12 LTS (android16-6.12-lts, KMI generation 7), IMPORTED, never compiled here.
#
# Branch seventeen ships the vanilla build of the kernel project (itel-rs4-kernel,
# Kleaf + Neutron clang), imported into the kernel package by import-kernel.sh,
# which gates it against both module sets first. The module sets, DTB and DTBO in
# the kernel package are the ones booted on the phone (6.12.119 first stage +
# vendor_dlkm); the MediaTek and RS4 modules are built from source (with the RS4
# 5.10 camera sensor drivers binary-grafted into imgsensor_isp6s.ko).
#
# TARGET_KERNEL_SOURCE stays only because kernel.mk generates the userspace kernel
# headers from it (generated_kernel_includes runs headers_install even with a
# forced prebuilt). The TARGET_KERNEL_CONFIG / clang / cross-compile settings below
# are what kernel.mk wants present to accept that source; nothing is compiled.
TARGET_KERNEL_PACKAGE := device/itel/S666LN-kernel
TARGET_KERNEL_SOURCE := kernel/itel/S666LN
TARGET_KERNEL_CONFIG := s666ln_defconfig
TARGET_KERNEL_CLANG_COMPILE := true
TARGET_KERNEL_CLANG_VERSION := r416183b

# Carried from the 5.10 branches, where these decided whether a from-source build
# kept the KMI (git history has the whole story). Here they only have to satisfy
# kernel.mk for the headers step: r416183b is in LineageOS's manifest snippet
# (prebuilts/clang/kernel/linux-x86/clang-r416183b, present in the PixelOS tree).
TARGET_KERNEL_NO_GCC := false
TARGET_KERNEL_CROSS_COMPILE_PREFIX := aarch64-linux-gnu-
# '=' on purpose: BUILD_TOP is not defined yet when BoardConfig.mk is parsed, so ':='
# would bake in /prebuilts/clang/... at the filesystem root ("clang: not found").
TARGET_KERNEL_CLANG_PATH = $(BUILD_TOP)/prebuilts/clang/kernel/linux-x86/clang-r416183b
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64

BOARD_PREBUILT_DTBOIMAGE := $(TARGET_KERNEL_PACKAGE)/dtbo.img
BOARD_PREBUILT_DTBIMAGE_DIR := $(TARGET_KERNEL_PACKAGE)/dtb
BOARD_INCLUDE_DTB_IN_BOOTIMG := true

# KMI gate inputs (see Android.mk and kmi-gate.py).
#
# Every prebuilt module is version-checked at load time against the kernel, and
# first-stage init loads vendor_boot strictly: one refused module there is a boot
# loop. The build itself never fails on it, which is why the gate exists. 6.12 has
# no module_layout symbol: kmi-gate.py resolves every import of every module
# (6.12's long-name __version_ext_* records included) against vmlinux.symvers and
# the other modules' exports, and checks each vermagic is 6.12.119-*.
KMI_VENDOR_MODULES_DIR := $(TARGET_KERNEL_PACKAGE)/modules/vendor_dlkm
KMI_RAMDISK_MODULES_DIR := $(TARGET_KERNEL_PACKAGE)/modules/vendor_boot

# THE KERNEL IS IMPORTED, BY DESIGN, and there is no from-source fallback on this
# branch: kernel/itel/S666LN is the 5.10 GKI fork, which cannot load a single 6.12
# module. A missing or partial import stops the build.
S666LN_KERNEL_PREBUILT := $(TARGET_KERNEL_PACKAGE)/prebuilt
S666LN_KERNEL_IMPORT := $(addprefix $(S666LN_KERNEL_PREBUILT)/,Image.gz vmlinux.symvers IMPORTED)
S666LN_KERNEL_PRESENT := $(wildcard $(S666LN_KERNEL_IMPORT))
ifneq ($(words $(S666LN_KERNEL_PRESENT)),3)
    $(error S666LN: no complete 6.12 kernel import in $(S666LN_KERNEL_PREBUILT) (missing: $(filter-out $(S666LN_KERNEL_PRESENT),$(S666LN_KERNEL_IMPORT))). Run device/itel/S666LN/import-kernel.sh <vanilla build outputs> and commit the kernel package)
endif
TARGET_PREBUILT_KERNEL := $(S666LN_KERNEL_PREBUILT)/Image.gz
# Required: without it kernel.mk compiles TARGET_KERNEL_SOURCE (FULL_KERNEL_BUILD
# stays true unless TARGET_FORCE_PREBUILT_KERNEL is set).
TARGET_FORCE_PREBUILT_KERNEL := true
# FULL_KERNEL_BUILD is false, so no Module.symvers is produced; the gate reads the
# import's vmlinux.symvers.
KMI_SYMVERS := $(S666LN_KERNEL_PREBUILT)/vmlinux.symvers

# Install the kernel package's modules byte for byte. The build strips modules by default, which
# drops the appended signature: this kernel enforces MODULE_SIG_PROTECT, so a stripped zram.ko loses
# kernel_read_file_from_path and the phone runs without zram (build 4 shipped zram/zsmalloc and
# Google's libarc4/rfkill stripped). Unsigned modules in the package are already debug-stripped.
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true
BOARD_DO_NOT_STRIP_VENDOR_RAMDISK_MODULES := true
BOARD_DO_NOT_STRIP_VENDOR_KERNEL_RAMDISK_MODULES := true
BOARD_DO_NOT_STRIP_RECOVERY_MODULES := true

# Kernel modules. _LOAD is mandatory: if left unset the build defaults it to the
# FULL module list, and neither partition loads all of what it carries
# (seventeen: vendor_dlkm ships 97 and loads 73, the rest load from vendor rc
# triggers; vendor_boot ships and loads 188). Orders are the ones booted on the
# phone.
#
# That paragraph was written on 2026-08-04. The assignments below were not, and
# for two days the tree documented the trap directly above the code falling into
# it. The fallback is build/make/core/Makefile:447 —
#
#     $(if $(BOARD_$(1)_KERNEL_MODULES_LOAD$(_sep)$(_kver)),,\
#       $(eval BOARD_$(1)_KERNEL_MODULES_LOAD... := $(BOARD_$(1)_KERNEL_MODULES...)))
#
# — so modules.load shipped as all 206 .ko in $(wildcard) order. That put
# mtk_wdt.ko at position 143 instead of 12, and mkp.ko at 67 instead of 1. LK
# arms the hardware watchdog before it jumps to the kernel, so the AP was reset
# before its own watchdog driver ever probed. Build 19 died at ~5 s with
#
#     [pmic_check_rst] AP Watchdog / wdt_status 0x2 / aee_exp_type:2
#
# seven times, until the bootloader marked the slot unbootable. No panic, no
# logcat, no USB enumeration: an HWT leaves no mrdump, so the only trace of it
# was in the MediaTek expdb partition.
#
# Stock ships all 206 .ko in the ramdisk and loads 171 of them, so the wildcard
# is correct for _MODULES; only _LOAD was ever missing.
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := \
    $(wildcard $(KMI_RAMDISK_MODULES_DIR)/*.ko)
BOARD_VENDOR_KERNEL_MODULES := \
    $(wildcard $(KMI_VENDOR_MODULES_DIR)/*.ko)

# Read the orders from the lists that ship beside the .ko files rather than
# copying 547 module names in here, so the two cannot drift. _LOAD takes full
# paths and must be a subset of _MODULES above; the build writes $(notdir) of
# each into modules.load, in this order.
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := \
    $(addprefix $(KMI_RAMDISK_MODULES_DIR)/,\
        $(shell cat $(KMI_RAMDISK_MODULES_DIR)/modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := \
    $(addprefix $(KMI_RAMDISK_MODULES_DIR)/,\
        $(shell cat $(KMI_RAMDISK_MODULES_DIR)/modules.load.recovery))
BOARD_VENDOR_KERNEL_MODULES_LOAD := \
    $(addprefix $(KMI_VENDOR_MODULES_DIR)/,\
        $(shell cat $(KMI_VENDOR_MODULES_DIR)/modules.load))

# A missing or unreadable list expands to nothing, which is indistinguishable
# from never setting _LOAD at all — i.e. silently back to the bug above. Fail
# the build instead of shipping another watchdog reset.
ifeq ($(strip $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD)),)
    $(error S666LN: $(KMI_RAMDISK_MODULES_DIR)/modules.load is missing or empty)
endif
ifeq ($(strip $(BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD)),)
    $(error S666LN: $(KMI_RAMDISK_MODULES_DIR)/modules.load.recovery is missing or empty)
endif
ifeq ($(strip $(BOARD_VENDOR_KERNEL_MODULES_LOAD)),)
    $(error S666LN: $(KMI_VENDOR_MODULES_DIR)/modules.load is missing or empty)
endif

# Recovery lives in vendor_boot; there is no dedicated recovery partition. [V]
#
# BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT is what actually enables
# BUILDING_RECOVERY_IMAGE for this layout (board_config.mk:501). Recovery
# resources ARE built — they are just packed into vendor_boot rather than a
# recovery.img. Without it, BUILDING_RECOVERY_IMAGE stays unset and
# BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE below errors out at line 1068.
#
# BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT is a separate, complementary
# variable; setting it alone does NOT enable recovery-resource building.
#
# TARGET_RECOVERY_FSTAB is load-bearing for the OTA ZIP, not just for recovery.
# build/make/core/Makefile:5021 does
#     ifeq ($(recovery_fstab),)
#       build_ota_package := false
#     endif
# and recovery_fstab (line 2337) is TARGET_RECOVERY_FSTAB, else a genrule, else
# $(TARGET_DEVICE_DIR)/recovery.fstab. This tree keeps its fstab under rootdir/
# and has no recovery.fstab, so with the variable unset all three fall through to
# empty and OTA packaging turns itself off silently.
#
# Nothing errors at that point. INTERNAL_OTA_PACKAGE_TARGET just becomes empty,
# so `bacon` ends up with no prerequisite and its recipe runs as
#     mv -f  out/.../crDroidAndroid-*.zip
# failing 3000 lines later with "mv: Needs 2 arguments" -- which says nothing
# about fstabs. Point it at the same fstab first-stage init and /vendor use.
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.mt6789

BOARD_USES_RECOVERY_AS_BOOT :=
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true
BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := true
TARGET_NO_RECOVERY := true
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true

# Partition sizes                                                       [V]
# super: block device 9,847,996,416 B (scatter 0x24AFC8000), group max
# 9,845,899,264 B — both read back from the stock super metadata (lpdump).
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864
# 8 MiB, NOT 32. Read off the device (blockdev --getsize64
# /dev/block/by-name/dtbo_a = 8388608), and it agrees with both stock's dtbo.img
# and the prebuilt in device/itel/S666LN-kernel, which are 8388608 bytes each.
#
# The 32 MiB value here was wrong and this whole block was marked [V] anyway.
# Nothing catches it at build time: the actual DTB payload is only 112,384 bytes,
# so avbtool happily pads the image out to whatever partition size is declared
# and produces a perfectly valid 32 MiB dtbo.img. It fails at FLASH time, four
# partitions into the payload:
#
#   Failed to perform REPLACE_BZ operation 36 ... in partition "dtbo"
#   Failed to flush cached data!: No space left on device (28)
#   ErrorCode::kDownloadOperationExecutionError (28)
#
# Verify partition sizes against the hardware, not against the scatter file.
BOARD_DTBOIMG_PARTITION_SIZE := 8388608

BOARD_SUPER_PARTITION_SIZE := 9847996416
BOARD_SUPER_PARTITION_GROUPS := mtk_dynamic_partitions

# Group max is DELIBERATELY well under the super size, and must stay that way.
#
# update_engine refuses a sideload when the sum of the target's group maxima
# exceeds the allocatable space of the super ALREADY ON THE DEVICE:
#
#   [ERROR] The maximum size of all groups for the target slot (9845899264) has
#           exceeded allocatable space for dynamic partitions 9125756928.
#   [ERROR] Error ErrorCode::kInstallDeviceOpenError (7)
#
# That check reads allocatable space from the EXISTING metadata, not from the
# block device. This device's super really is 9,847,996,416 B and stock's
# metadata says so, but a previously-installed ROM had written metadata
# declaring 9,126,805,504 — so every user coming from that ROM hit a hard
# install failure, while anyone coming from stock did not. That asymmetry is why
# it survived to a flash attempt.
#
# Claiming the whole super bought nothing: these six partitions total ~2.05 GB.
#
# Do NOT "restore" this to the stock 9845899264 to match lpdump. It is not a
# fidelity value; it is a compatibility ceiling.
#
# 🔴 LOWERED 8 GiB -> 4 GiB, 2026-08-11, measured on hardware. 8 GiB installs
# through OrangeFox and CANNOT be sideloaded from our own recovery:
#
#   [ERROR:dynamic_partition_control_android.cc(916)] The maximum size of all
#     groups for the target slot (8589934592) has exceeded HALF OF allocatable
#     space for dynamic partitions 4923473920.
#
# The load-bearing words are "HALF OF". update_engine halves the budget when it
# cannot use Virtual A/B snapshots, because then BOTH slots' partitions must be
# resident in super at once. In recovery it cannot: update_engine_sideload links
# the snapshot STUB, which announces itself in the same log --
#
#   snapshot_stub.cpp:168  UnmapAllSnapshots should never be called
#
# -- and `ro.virtual_ab.enabled` reads empty there. That is how sideload works on
# this platform, not a misconfiguration to chase.
#
# So the ceiling is half of allocatable space in the SMALLEST super geometry
# seen in the field, not all of it:
#
#   stock super       9,846,947,840 allocatable  ->  half  4,923,473,920
#   other ROM's super 9,125,756,928 allocatable  ->  half  4,562,878,464   <- binding
#   this value        4,294,967,296                     fits both, 268 MB spare
#   actual content    ~2.05 GB                          2x headroom remains
#
# Why this was invisible until now: OrangeFox carries full snapshot support, so
# it got the WHOLE allocatable space and 8 GiB passed. Every install this
# project has ever done went through it. The value was only ever tested against
# the one recovery that hides the constraint -- and shipping our own recovery is
# precisely what stops hiding it. Anyone sideloading this ROM without OrangeFox
# would have hit this, so it is a release blocker, not a local inconvenience.
#
# Lower this further only against a measurement; raising it breaks sideload.
BOARD_MTK_DYNAMIC_PARTITIONS_SIZE := 4294967296
BOARD_MTK_DYNAMIC_PARTITIONS_PARTITION_LIST := \
    odm_dlkm \
    product \
    system \
    system_ext \
    vendor \
    vendor_dlkm

# Filesystems — stock uses erofs for the read-mostly partitions and ext4
# for the two dlkm ones.                                                [V]
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_ODM_DLKM := odm_dlkm
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm

BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODM_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_EROFS_COMPRESSOR := lz4hc,9
BOARD_EROFS_PCLUSTER_SIZE := 262144

TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# Vendor security patch level. THIS IS LOAD-BEARING; it is not cosmetic.
#
# build/make/core/main.mk does
#     ADDITIONAL_VENDOR_PROPERTIES += ro.vendor.build.security_patch=$(VENDOR_SECURITY_PATCH)
# and nothing anywhere else in the tree defines VENDOR_SECURITY_PATCH, so
# without this line the property ships EMPTY:
#     ro.vendor.build.security_patch=
#
# The Trustonic KeyMint HAL reads it to set Tag::VENDOR_PATCHLEVEL. An empty
# value leaves the TA unconfigured, and every generateKey then fails with
# KeyMint error -49 (KEYMINT_NOT_CONFIGURED). vold cannot mint the metadata
# encryption key, /data cannot be prepared, and init reboots to recovery:
#     vold: keystore2 Keystore generateKey returned service specific error: -49
#     vold: read_key failed in mountFstab
#     vdc: Command: cryptfs init_user0 Failed
#     reboot: Restarting system with command 'recovery'
# which presents as a bootloop, not as a keystore error.
#
# 2025-04-05 is what stock ships (vendor_ex/build.prop). It must match stock
# rather than PLATFORM_SECURITY_PATCH, because the vendor blobs ARE that stock
# build and the TA was provisioned against it.
VENDOR_SECURITY_PATCH := 2025-04-05

# Metadata / Virtual A/B                                                [V]
#
# Only the BOARD_* half belongs here. PRODUCT_USE_DYNAMIC_PARTITIONS and
# PRODUCT_VIRTUAL_AB_OTA are product variables: board_config.mk marks PRODUCT_*
# readonly before it includes this file, so assigning them here fails with
# "cannot assign to readonly variable". They live in device.mk instead.
BOARD_USES_METADATA_PARTITION := true

# AVB. The stock chain is signed with the public AOSP test key, so this
# offers no real protection; it is kept as-is so verified boot stays green
# under the device's patched LK. Real signing keys are a ROM decision and
# belong in the build recipe, not here.                                 [V]
#
# 🔴 Verification ENABLED (no `--flags 2`) -- mandatory on Android 17 under the
# patched (fenrir) LK. That LK reports verifiedbootstate=green, which libfs_avb
# reads as LOCKED, and since A17 AvbHandle::Open() checks the bootloader's
# androidboot.vbmeta.{size,hash_alg,digest} ALWAYS (A16 skipped it for a
# VERIFICATION_DISABLED vbmeta). With `--flags 2` libavb in the LK publishes no
# vbmeta.* at all, so first-stage init died "vbmeta digest error isn't allowed"
# 7 ms after mounting /metadata and rebooted to the bootloader (PixelOS build 6,
# a 14 s loop). The same images re-signed with flags 0 booted past first stage.
#
# Chained rollback indexes are 0, as proven on the phone: an LK that believes it
# is locked may store a verified rollback index, and a stored security-patch date
# can never be lowered again (an older-SPL stock vbmeta would then be refused).
BOARD_AVB_ENABLE := true
BOARD_AVB_ALGORITHM := SHA256_RSA2048
BOARD_AVB_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_ROLLBACK_INDEX := 1
BOARD_AVB_VBMETA_SYSTEM := product system system_ext
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

# vbmeta_vendor. AB_OTA_PARTITIONS lists it, but without this block the build
# never creates the image and target-files packaging dies with
#   AssertionError: Failed to find vbmeta_vendor.img
# at 99%, after every partition image has already been built.
#
# Contents and rollback index location read back from the stock images with
# avbtool info_image, not guessed:
#
#   stock vbmeta        chains boot (RIL 3), vbmeta_system (RIL 2),
#                       vbmeta_vendor (RIL 4), and carries direct descriptors
#                       for dtbo, vendor_boot, odm_dlkm, system_ext, vendor_dlkm
#   stock vbmeta_vendor exactly one hashtree descriptor: vendor
#
# So vbmeta_vendor chains ONLY vendor. vendor_dlkm and odm_dlkm are deliberately
# not listed: stock keeps them in the main vbmeta, and moving them here would
# change which image the bootloader must verify them from.
BOARD_AVB_VBMETA_VENDOR := vendor
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := 0
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 4

# Display                                                              [V]
TARGET_SCREEN_DENSITY := 273

# OTA device assert -- PIN pre-device, DO NOT let it follow ro.product.device.
#
# 🔴 This line is a PREREQUISITE for the ro.product.property_source_order change,
# and it must land FIRST, in its own build if need be. On its own it is a no-op:
# pre-device already reads S666LN today. Its whole job is to still read S666LN
# after the identity fix moves ro.product.device to itel-S666LN.
#
# The chain, read on the branch we build rather than assumed:
#
#   build/make/core/Makefile:5433   ota_override_device=$(TARGET_OTA_ASSERT_DEVICE)
#                                   -> META/misc_info.txt
#   releasetools/common.py:433      self._device = info_dict.get(
#                                       "ota_override_device",
#                                       self.GetOemProperty("ro.product.device"))
#   releasetools/ota_utils.py:322   metadata_dict['pre-device'] = ...
#
# ⚠ And releasetools resolves ro.product.device through the SAME source order
# init does -- common.py:536 reads ro.product.property_source_order -- so
# without this line the identity change silently rewrites pre-device in the
# generated package. It is not a runtime-only property.
#
# What that would cost: the recovery refuses a package whose pre-device it does
# not recognise (installcommand.cpp:145-169, check_newer_ab_build), matching it
# against its own ro.product.device / ro.product.model / ro.product.name /
# ro.twrp.target.devices. Every user on an older or third-party recovery would
# be locked out of the ROM entirely. The recovery half is already handled
# (recovery_itel_S666LN/BoardConfig.mk:57 asserts all three names) but that only
# helps users who update recovery FIRST -- which is why this side matters more.
#
# 🪤 The ROM zip is a pure A/B payload package with no update-binary and no edify
# updater-script, so "there is no device assert" looks true and is not. The
# assert lives in the recovery's AB path. And CheckPackageMetadata IS commented
# out at twrpinstall/install.cpp:340 -- but that is the OTHER install path, so
# checking only that one also misleads.
#
# Single value, not a list: pre-device is a join of this variable, so a
# comma-separated list would produce a pre-device string matching nothing.
TARGET_OTA_ASSERT_DEVICE := S666LN

# Properties — a value containing a space must be set through these raw
# .prop files, not PRODUCT_*_PROPERTIES.
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/configs/properties/system.prop
# Identity: itel's by default; a ROM product makefile may set S666LN_IDENTITY_PROP
# (and _PRODUCT_PROP / _VENDOR_PROP) to its own files (aicp_S666LN.mk: Pixel 10).
TARGET_SYSTEM_PROP += $(or $(S666LN_IDENTITY_PROP),$(DEVICE_PATH)/configs/properties/identity-itel.prop)
TARGET_PRODUCT_PROP += $(S666LN_IDENTITY_PRODUCT_PROP)
TARGET_VENDOR_PROP += $(S666LN_IDENTITY_VENDOR_PROP)
TARGET_VENDOR_PROP += $(DEVICE_PATH)/configs/properties/vendor.prop

# SELinux
include device/mediatek/sepolicy_vndr/SEPolicy.mk
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/private
SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/public
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# Hardware
#
# BOARD_HAS_MTK_HARDWARE gates hardware/mediatek/Android.mk, which is
#   ifeq ($(BOARD_HAS_MTK_HARDWARE),true)
#   include $(call all-subdir-makefiles)
#   endif
# Without it none of that repo's make-based modules are built AND the nested
# hardware/mediatek/wlan is never descended into, so libwifi-hal-mt66xx does not
# exist and frameworks/opt/net/wifi fails with
#   "libwifi-hal (SHARED_LIBRARIES) missing libwifi-hal-mt66xx (STATIC_LIBRARIES)".
# Its Android.bp modules are picked up regardless, which is why the soong-side
# collisions appeared before this was noticed.
BOARD_HAS_MTK_HARDWARE := true
BOARD_HAVE_BLUETOOTH := true
# BOARD_WLAN_DEVICE is deliberately UNSET on lineage-23.2. 23.2's
# frameworks/opt/net/wifi/libwifi_hal/Android.bp maps `MediaTek` to a cc_defaults
# named libwifi-hal-mediatek that no repo defines (hardware/mediatek/wlan now
# ships libwifi-hal-wrapper instead), and soong analysis of this product stopped
# on it in 5 s ("depends on undefined module"). Its only other reader is
# wpa_supplicant/hostapd's driver select(), where `MediaTek` already fell to
# `default` -- so unset changes no compiled flag there, and libwifi-hal resolves
# to libwifi-hal-fallback, which nothing on this device runs: the Wi-Fi HAL is
# stock's (wifi@1.0-service-stock + libwifi-hal-stock, the A13-proven pair).
# LineageOS 23.2's MediaTek pattern is the alternative if the A16 framework
# turns the HIDL HAL away: AIDL android.hardware.wifi-service with
# WIFI_MULTIPLE_VENDOR_HALS + libwifi-hal-wrapper, which dlopens stock's
# libwifi-hal.so renamed libwifi-hal-mtk.so (pre-U-QPR2 struct flags).
# 🔴 WPA_SUPPLICANT_VERSION, BOARD_WPA_SUPPLICANT_DRIVER, BOARD_HOSTAPD_DRIVER,
# WPA_BUILD_HOSTAPD and WIFI_HIDL_UNIFIED_SUPPLICANT_SERVICE_RC_ENTRY were all
# here and are all GONE. They existed to build wpa_supplicant and hostapd from
# source; option B takes stock's A12 daemons instead, and every one of these
# would then be an inert setting -- the `vendor_mtk_powerhal_prop` shape, a line
# that looks load-bearing and does nothing.
#
# WHY the source daemons had to go. Under a v31 vendor namespace they are the one
# class tools/v31-delta-check.py calls B2 -- not fixable by a rename, because
# there is nothing to rename to:
#
#   bin/hw/wpa_supplicant  ->  android.hardware.wifi.supplicant-V1-ndk.so
#   bin/hw/hostapd         ->  android.hardware.wifi.hostapd-V1-ndk.so
#
# Both AIDL libraries are Android-13-only and exist in NO v31 set. So the daemons
# would take v31 libutils/libbinder from /vendor while those libraries arrived
# from the v33 apex, which is a separate linker namespace carrying v33's core:
# the two-libutils condition, relocated into Wi-Fi.
#
# 🔑 ONE VARIABLE removes both modules, and it is cheaper than the rename this
# looked like it would need. external/wpa_supplicant_8/Android.mk wraps BOTH
# sub-makefiles in
#
#   ifneq ($(filter VER_0_8_X VER_2_1_DEVEL,$(WPA_SUPPLICANT_VERSION)),)
#     include $(S_LOCAL_PATH)/hostapd/Android.mk $(S_LOCAL_PATH)/wpa_supplicant/Android.mk
#
# so with WPA_SUPPLICANT_VERSION unset the kati modules `wpa_supplicant` and
# `hostapd` are never DEFINED -- not merely unrequested. That matters because
# they are kati (hostapd/Android.mk:1171, wpa_supplicant/Android.mk:1784), and a
# kati module name is emitted on every build whether or not anything asks for it,
# with no soong `prefer:` displacement to rescue a same-named prebuilt. Leaving
# them defined would have forced `-stock` renames on both binaries AND a
# blob_fixup sed on each rc. Unsetting one variable avoids all of it, and stock's
# daemons keep their real filenames so their rc files need no patching.
#
# Checked before removing: nothing else in this tree reads these variables, and
# nothing requests libwpa_client. The other readers of WPA_SUPPLICANT_VERSION in
# the tree are hardware/qcom/wlan and hardware/broadcom/wlan, neither of which is
# this SoC.
#
# (lineage-20.0 kept BOARD_WLAN_DEVICE to make soong resolve libwifi-hal; on
# lineage-23.2 it is unset -- see the note at its old place above.)
#
# ⚠ The framework side is what makes this legal, and it was read on the branch we
# build rather than assumed. packages/modules/Wifi
# .../SupplicantStaIfaceHal.java:812-822 selects the implementation at runtime:
#
#   if (SupplicantStaIfaceHalAidlImpl.serviceDeclared())      -> AIDL
#   else if (SupplicantStaIfaceHalHidlImpl.serviceDeclared()) -> HIDL
#
# AIDL is tried FIRST, so the swap is all-or-nothing: the AIDL VINTF fragments
# must go at the same time as the daemons, or the framework declares AIDL, finds
# no implementation, and Wi-Fi is dead in a way that looks nothing like this
# change. configs/vintf/manifest/ now carries stock's HIDL declarations instead
# (supplicant @1.4, hostapd @1.3 plus vendor.transsion...hostapd@1.0).

# Inherit the proprietary blob makefiles
include vendor/itel/S666LN/BoardConfigVendor.mk
