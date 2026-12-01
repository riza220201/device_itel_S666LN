#!/usr/bin/env python3
#
# SPDX-FileCopyrightText: 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Dynamic-table pointers vs the sections they name, for ELFs that went through patchelf.
#
#   tools/dyntables.py <dir|file>...     scan; exit 1 if any table pointer is stale
#   import dyntables; dyntables.repair(path)   (extract-files.py's last fixup on every ELF)
#
# WHY: patchelf grows .dynstr for a longer NEEDED/SONAME (every `-hot60` / `-stock` rename),
# moves the sections in front of it to a new segment and fills their old bytes with 'X'. It
# rewrites the dynamic tags it knows -- and Android's own DT_ANDROID_RELR (0x6fffe000) is not
# one of them. PixelOS build 6: android.hardware.graphics.common@1.1-hot60.so kept
# DT_ANDROID_RELR = 0x3b8 (now 'XXXXXXXX') while .relr.dyn sat at 0x20000; the linker applied
# 0x5858585858585858 + load bias as relocation targets and every process loading the lib died
# in soinfo::relocate() (zygote's mapper preload, composer, allocator, c2, camera, NN shim).
# Proven on the phone: LD_PRELOAD of that file -> SIGSEGV, fault addr 0x585858d525ed3858;
# the repaired copy -> rc 0.
import os
import struct
import sys

DT_ANDROID_REL, DT_ANDROID_RELA = 0x6000000F, 0x60000011
DT_RELR, DT_ANDROID_RELR = 36, 0x6FFFE000
SHT_RELR, SHT_ANDROID_REL, SHT_ANDROID_RELA, SHT_ANDROID_RELR = 19, 0x60000001, 0x60000002, 0x6FFFFF00

# tag -> the section type it must point at (one section of that type => the tag is checkable)
TAG_SECTION = {
    DT_ANDROID_RELR: SHT_ANDROID_RELR,
    DT_RELR: SHT_RELR,
    DT_ANDROID_RELA: SHT_ANDROID_RELA,
    DT_ANDROID_REL: SHT_ANDROID_REL,
}
# every tag whose value is an address of a table the linker reads
POINTER_TAGS = {
    4: 'HASH', 5: 'STRTAB', 6: 'SYMTAB', 7: 'RELA', 17: 'REL', 23: 'JMPREL',
    25: 'INIT_ARRAY', 26: 'FINI_ARRAY', DT_RELR: 'RELR', 0x6FFFFEF5: 'GNU_HASH',
    0x6FFFFFF0: 'VERSYM', 0x6FFFFFFC: 'VERDEF', 0x6FFFFFFE: 'VERNEED',
    DT_ANDROID_REL: 'ANDROID_REL', DT_ANDROID_RELA: 'ANDROID_RELA', DT_ANDROID_RELR: 'ANDROID_RELR',
}
X8 = b'X' * 8


class Elf:
    def __init__(self, data):
        if data[:4] != b'\x7fELF' or data[5] != 1:
            raise ValueError('not a little-endian ELF')
        self.data = data
        self.is64 = data[4] == 2
        if self.is64:
            (self.phoff, self.shoff) = struct.unpack_from('<QQ', data, 0x20)
            (self.phentsize, self.phnum, self.shentsize, self.shnum) = struct.unpack_from('<HHHH', data, 0x36)
        else:
            (self.phoff, self.shoff) = struct.unpack_from('<II', data, 0x1C)
            (self.phentsize, self.phnum, self.shentsize, self.shnum) = struct.unpack_from('<HHHH', data, 0x2A)

    def phdrs(self):
        for i in range(self.phnum):
            o = self.phoff + i * self.phentsize
            if self.is64:
                p_type, _, p_offset, p_vaddr, _, p_filesz, p_memsz, _ = struct.unpack_from('<IIQQQQQQ', self.data, o)
            else:
                p_type, p_offset, p_vaddr, _, p_filesz, p_memsz, _, _ = struct.unpack_from('<IIIIIIII', self.data, o)
            yield p_type, p_offset, p_vaddr, p_filesz, p_memsz

    def shdrs(self):
        for i in range(self.shnum if self.shoff else 0):
            o = self.shoff + i * self.shentsize
            if self.is64:
                _, sh_type, _, sh_addr, sh_offset, sh_size = struct.unpack_from('<IIQQQQ', self.data, o)
            else:
                _, sh_type, _, sh_addr, sh_offset, sh_size = struct.unpack_from('<IIIIII', self.data, o)
            yield sh_type, sh_addr, sh_offset, sh_size

    def v2o(self, va):
        for p_type, p_offset, p_vaddr, p_filesz, _ in self.phdrs():
            if p_type == 1 and p_vaddr <= va < p_vaddr + p_filesz:
                return va - p_vaddr + p_offset
        return None

    def dynamic(self):
        """[(file offset of the entry's value, tag, value)] up to DT_NULL."""
        dyn = next(((off, sz) for t, off, _, sz, _ in self.phdrs() if t == 2), None)
        if dyn is None:
            return []
        off, size = dyn
        fmt, esz = ('<qQ', 16) if self.is64 else ('<iI', 8)
        out = []
        for i in range(off, off + size, esz):
            tag, val = struct.unpack_from(fmt, self.data, i)
            if tag == 0:
                break
            out.append((i + esz // 2, tag, val))
        return out


def problems(data):
    """Human-readable stale-pointer findings for one ELF image (bytes)."""
    elf = Elf(data)
    out = []
    by_type = {}
    for sh_type, sh_addr, _, sh_size in elf.shdrs():
        by_type.setdefault(sh_type, []).append((sh_addr, sh_size))
    for _, tag, val in elf.dynamic():
        if tag in POINTER_TAGS:
            off = elf.v2o(val)
            if off is not None and elf.data[off:off + 8] == X8:
                out.append(f'DT_{POINTER_TAGS[tag]} {val:#x} points at patchelf X-fill')
        if tag in TAG_SECTION and len(by_type.get(TAG_SECTION[tag], [])) == 1:
            sec_addr = by_type[TAG_SECTION[tag]][0][0]
            if sec_addr != val:
                out.append(f'DT_{POINTER_TAGS[tag]} {val:#x} != its section at {sec_addr:#x}')
    return out


def repair(file_path):
    """Point Android's relocation-table tags back at their sections. Returns the changes made."""
    with open(file_path, 'rb') as f:
        data = bytearray(f.read())
    if data[:4] != b'\x7fELF':
        return []
    elf = Elf(bytes(data))
    by_type = {}
    for sh_type, sh_addr, _, sh_size in elf.shdrs():
        by_type.setdefault(sh_type, []).append(sh_addr)
    changes = []
    for val_off, tag, val in elf.dynamic():
        if tag not in TAG_SECTION:
            continue
        secs = by_type.get(TAG_SECTION[tag], [])
        if len(secs) != 1:
            if secs:
                raise AssertionError(f'{file_path}: {len(secs)} sections for DT_{POINTER_TAGS[tag]}')
            continue
        if secs[0] != val:
            struct.pack_into('<Q' if elf.is64 else '<I', data, val_off, secs[0])
            changes.append(f'DT_{POINTER_TAGS[tag]} {val:#x} -> {secs[0]:#x}')
    if changes:
        with open(file_path, 'wb') as f:
            f.write(data)
        left = problems(bytes(data))
        if left:
            raise AssertionError(f'{file_path}: still stale after repair: {left}')
    return changes


def scan(paths):
    """[(path, [problems])] for every ELF under paths (symlinks skipped)."""
    found, n = [], 0
    for top in paths:
        walk = [(os.path.dirname(top), [], [os.path.basename(top)])] if os.path.isfile(top) else os.walk(top)
        for dp, _, fns in walk:
            for fn in fns:
                p = os.path.join(dp, fn)
                if os.path.islink(p):
                    continue
                with open(p, 'rb') as f:
                    if f.read(4) != b'\x7fELF':
                        continue
                    f.seek(0)
                    data = f.read()
                n += 1
                try:
                    bad = problems(data)
                except (ValueError, struct.error) as e:
                    bad = [f'unparsable: {e}']
                if bad:
                    found.append((p, bad))
    return n, found


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__ or 'usage: dyntables.py <dir|file>...')
    n, found = scan(sys.argv[1:])
    for p, bad in found:
        print(f'STALE {p}: {"; ".join(bad)}')
    print(f'dyntables: {n} ELFs, {len(found)} with stale dynamic-table pointers')
    sys.exit(1 if found else 0)
