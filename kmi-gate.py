#!/usr/bin/env python3
"""KMI gate for the 6.12 kernel (android16-6.12-lts, KMI generation 7).

    kmi-gate.py <vmlinux.symvers> <modules dir> [--loaded <modules dir>] [--release <prefix>]

Every module in <modules dir> (all *.ko, not only modules.load: vendor_dlkm also
carries modules that stock rc triggers load later) must resolve each import it
records (__versions, and 6.12's __version_ext_crcs/__version_ext_names for long
names) to the same CRC, either from the kernel (vmlinux.symvers) or from an
export of another module in the same set or in --loaded (the first stage, when
the set is vendor_dlkm). Every name in modules.load / modules.load.recovery must
exist, and every module's vermagic must start with --release (the build passes the imported kernel's,
read from prebuilt/IMPORTED; the default 6.12.119- is only a fallback for manual runs).

Why this replaced the 5.10 gate (kmi-check.py): 6.12 has no module_layout
symbol to compare, and its modversions keep long symbol names outside
__versions, so the old reader saw only part of the imports. A module whose CRC
disagrees is refused at load time; first-stage init loads strictly, so one
refusal in vendor_boot is a boot loop, and the build itself never fails on it.
This is tools/dt612/modset-gate.py from the device-tree project (the gate every
6.12 probe passed before it went on the phone), checking whole sets.
"""
import os
import struct
import sys


def secs(d):
    shoff, = struct.unpack_from('<Q', d, 0x28)
    es, n, si = struct.unpack_from('<HHH', d, 0x3a)
    sh = [struct.unpack_from('<IIQQQQIIQQ', d, shoff + i * es) for i in range(n)]
    so = sh[si][4]
    return {d[so + s[0]:d.index(b'\0', so + s[0])].decode(): s for s in sh}, sh


def imports(d, s):
    out = {}
    if '__versions' in s:
        o, z = s['__versions'][4], s['__versions'][5]
        for i in range(0, z, 64):
            c, = struct.unpack_from('<Q', d, o + i)
            out[d[o + i + 8:o + i + 64].split(b'\0')[0].decode()] = c & 0xffffffff
    if '__version_ext_crcs' in s:
        c = s['__version_ext_crcs']
        nm = s['__version_ext_names']
        names = d[nm[4]:nm[4] + nm[5]].split(b'\0')
        for i in range(c[5] // 4):
            out[names[i].decode()] = struct.unpack_from('<I', d, c[4] + 4 * i)[0]
    return out


def exports(d, s, sh):
    """name -> crc, from .symtab: __ksymtab_<name> marks an export, __crc_<name> holds its CRC."""
    sym, strt = s.get('.symtab'), s.get('.strtab')
    if not sym:
        return {}
    names, crcs = set(), {}
    for i in range(sym[5] // 24):
        st_name, _info, _other, st_shndx, st_value, _size = struct.unpack_from(
            '<IBBHQQ', d, sym[4] + i * 24)
        nm = d[strt[4] + st_name:d.index(b'\0', strt[4] + st_name)].decode()
        if nm.startswith('__ksymtab_'):
            names.add(nm[10:])
        elif nm.startswith('__crc_'):
            crcs[nm[6:]] = (st_shndx, st_value)
    out = {}
    for nm in names:
        out[nm] = None
        if nm in crcs:
            idx, val = crcs[nm]
            if idx < len(sh) and sh[idx][1] != 8:          # not SHT_NOBITS
                out[nm] = struct.unpack_from('<I', d, sh[idx][4] + val)[0]
    return out


def load_set(mdir):
    mods = {}
    for f in sorted(os.listdir(mdir)):
        if f.endswith('.ko'):
            d = open(os.path.join(mdir, f), 'rb').read()
            s, sh = secs(d)
            vm = [x for x in d.split(b'\0') if x.startswith(b'vermagic=')]
            mods[f] = (imports(d, s), exports(d, s, sh), vm[0].decode()[9:] if vm else '?')
    return mods


def main():
    args = sys.argv[1:]
    loaded_dir, release = None, '6.12.119-'
    if '--loaded' in args:
        i = args.index('--loaded'); loaded_dir = args[i + 1]; del args[i:i + 2]
    if '--release' in args:
        i = args.index('--release'); release = args[i + 1]; del args[i:i + 2]
    if len(args) != 2:
        sys.exit(__doc__)
    symvers, mdir = args
    if not os.path.isfile(symvers):
        sys.exit(f'KMI GATE: {symvers} not found')

    kern = {}
    for line in open(symvers):
        p = line.rstrip('\n').split('\t')
        if len(p) >= 3 and p[2] == 'vmlinux':
            kern[p[1]] = int(p[0], 16)
    if not kern:
        sys.exit(f'KMI GATE: no vmlinux exports in {symvers}')

    mods = load_set(mdir)
    if not mods:
        sys.exit(f'KMI GATE: no .ko in {mdir}')
    prov = {}
    for f, (_, ex, _) in mods.items():
        for k, c in ex.items():
            prov.setdefault(k, []).append((f, c))
    if loaded_dir:
        for f, (_, ex, _) in load_set(loaded_dir).items():
            for k, c in ex.items():
                prov.setdefault(k, []).append(('loaded:' + f, c))

    bad = 0
    for lst in ('modules.load', 'modules.load.recovery'):
        p = os.path.join(mdir, lst)
        if os.path.exists(p):
            for name in (l.strip() for l in open(p)):
                if name and name not in mods:
                    print(f'  ABSENT   {lst}: {name}'); bad += 1

    nref = 0
    vms = {}
    for f, (imp, _, vm) in mods.items():
        vms.setdefault(vm, []).append(f)
        if not vm.startswith(release):
            print(f'  VERMAGIC {f}: {vm!r} (want {release}*)'); bad += 1
        for k, c in sorted(imp.items()):
            nref += 1
            if k in kern:
                if kern[k] != c:
                    print(f'  BAD      {f}: {k} wants {c:#010x}, kernel has {kern[k]:#010x}'); bad += 1
                continue
            ps = prov.get(k)
            if not ps:
                print(f'  MISSING  {f}: {k} ({c:#010x})'); bad += 1
            elif not any(pc == c for _, pc in ps):
                have = ', '.join(f'{pf} {pc:#010x}' if pc is not None else f'{pf} ?' for pf, pc in ps)
                print(f'  BAD      {f}: {k} wants {c:#010x}, {have}'); bad += 1
    for vm, fs in sorted(vms.items()):
        print(f'  vermagic {len(fs):3d}: {vm.split()[0]}')
    print(f'KMI gate: {mdir}: {len(mods)} modules, {nref} imports, problems {bad}'
          f'{" (with " + loaded_dir + " loaded)" if loaded_dir else ""}')
    if bad:
        sys.exit('KMI GATE FAILED: these modules would be refused at load time on this kernel')


if __name__ == '__main__':
    main()
