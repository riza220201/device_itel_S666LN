#!/bin/bash
#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# REQUIRED on branch seventeen: import the 6.12 kernel built from source
# (github.com/riza220201/kernel_itel_S666LN, rs4/build-all.sh: Kleaf, Neutron clang).
# This branch never compiles a kernel and has no from-source fallback (BoardConfig.mk
# stops the build without the import).
#
#   import-kernel.sh <dir> <source>
#
# <source> is written into IMPORTED as the provenance record, so name the public tree
# and commit the kernel was built from, e.g.
#   "github.com/riza220201/kernel_itel_S666LN @ 1ca263b9e094 (rs4/build-all.sh)"
# A local path is refused: IMPORTED is published with the package.
#
# <dir> holds the outputs of ONE vanilla build (./build.sh vanilla), copied out of
# bazel-bin/common/kernel_aarch64/:
#   Image.gz                    the kernel
#   vmlinux.symvers             its exported-symbol CRCs, read by the KMI gate
#   kernel_aarch64_dot_config   provenance only
#   zram.ko, zsmalloc.ko        the SAME build's signed modules (see below)
#
# 🔴 zram.ko and zsmalloc.ko are kernel-coupled. The kernel enforces
# MODULE_SIG_PROTECT: an unsigned zram.ko, or one signed by any other build (each
# build signs with a fresh key), is refused ("Protected symbol:
# kernel_read_file_from_path (err -13)") and the phone runs without zram. They ship
# in the kernel package's vendor_dlkm, so they are copied from the same <dir> as
# the Image, and this script refuses a pair whose vermagic is not the Image's.
#
# The import is gated before anything is copied: every module in both module sets
# must resolve every import against this kernel's vmlinux.symvers (kmi-gate.py).
#
# The kernel package TRACKS prebuilt/: commit it there after an import.

set -e

MY_DIR="$(cd "$(dirname "$0")" && pwd)"
USAGE="usage: import-kernel.sh <dir with Image.gz vmlinux.symvers kernel_aarch64_dot_config zram.ko zsmalloc.ko> <source>"
SRC="${1:?${USAGE}}"
SOURCE="${2:?${USAGE}}"
case "${SOURCE}" in
    /*|~*|./*|../*|*/home/*|*/mnt/*) echo "!! <source> must name the public tree and commit, not a local path: ${SOURCE}" >&2; exit 1 ;;
esac
KPKG="${MY_DIR}/../S666LN-kernel"
DEST="${KPKG}/prebuilt"
VDLKM="${KPKG}/modules/vendor_dlkm"
VBOOT="${KPKG}/modules/vendor_boot"

for f in Image.gz vmlinux.symvers kernel_aarch64_dot_config zram.ko zsmalloc.ko; do
    [ -f "${SRC}/${f}" ] || { echo "!! missing: ${SRC}/${f}" >&2; exit 1; }
done

BANNER=$(zcat "${SRC}/Image.gz" | strings -a | LC_ALL=C grep -a -m1 -E '^Linux version 6\.12\.' || true)
[ -n "${BANNER}" ] || { echo "!! ${SRC}/Image.gz: no 'Linux version 6.12.*' banner" >&2; exit 1; }
RELEASE=$(echo "${BANNER}" | awk '{print $3}')
echo "Importing ${RELEASE} from ${SRC}"
echo "  ${BANNER}"
case "${RELEASE}" in
    *ksu*|*KSU*|*Z) echo "!! ${RELEASE} looks like a root (KernelSU) build: the ROM ships vanilla" >&2; exit 1 ;;
esac

for m in zram.ko zsmalloc.ko; do
    vm=$(strings -a "${SRC}/${m}" | LC_ALL=C grep -a -m1 '^vermagic=' | cut -d= -f2 | awk '{print $1}')
    [ "${vm}" = "${RELEASE}" ] || { echo "!! ${m}: vermagic ${vm}, kernel ${RELEASE}: not this build's" >&2; exit 1; }
    tail -c 28 "${SRC}/${m}" | grep -aq '~Module signature appended~' \
        || { echo "!! ${m} is not signed: MODULE_SIG_PROTECT refuses it" >&2; exit 1; }
done

# Stage the zram pair first, so the gate sees the vendor_dlkm that will ship.
cp -f "${SRC}/zram.ko" "${SRC}/zsmalloc.ko" "${VDLKM}/"

python3 "${MY_DIR}/kmi-gate.py" "${SRC}/vmlinux.symvers" "${VBOOT}" --release "${RELEASE%%-*}-" \
    || { echo "!! KMI gate FAILED for vendor_boot -- refusing to import" >&2; exit 1; }
python3 "${MY_DIR}/kmi-gate.py" "${SRC}/vmlinux.symvers" "${VDLKM}" --loaded "${VBOOT}" --release "${RELEASE%%-*}-" \
    || { echo "!! KMI gate FAILED for vendor_dlkm -- refusing to import" >&2; exit 1; }

mkdir -p "${DEST}"
cp -f "${SRC}/Image.gz"                  "${DEST}/Image.gz"
cp -f "${SRC}/vmlinux.symvers"           "${DEST}/vmlinux.symvers"
cp -f "${SRC}/kernel_aarch64_dot_config" "${DEST}/kernel.config"

{
    echo "variant:   vanilla"
    echo "source:    ${SOURCE}"
    echo "kernel:    ${BANNER}"
    echo "imported:  $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
    echo "sha256:"
    (cd "${DEST}" && sha256sum Image.gz vmlinux.symvers kernel.config | sed 's/^/  /')
    (cd "${VDLKM}" && sha256sum zram.ko zsmalloc.ko | awk '{print "  " $1 "  vendor_dlkm/" $2}')
} > "${DEST}/IMPORTED"

echo
echo "Imported to ${DEST}; zram.ko + zsmalloc.ko refreshed in ${VDLKM}."
echo "Commit both in the kernel package."
