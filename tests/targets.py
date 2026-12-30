"""Vérifie les exécutables et bibliothèques croisés sans dépendance externe."""
from pathlib import Path
import hashlib
import platform
import struct
import subprocess
import sys

compiler, directory, target = sys.argv[1:]
arch, os = target.split("-")
arm = arch == "aarch64"
root = Path(directory)


def compile_target(src, name, *options):
    path = root / name
    subprocess.run([compiler, "compiler", src, "--std", "std", "--cible",
                    target, "-o", path, *options], check=True)
    return path.read_bytes()


def elf(data, library):
    assert data[:6] == b"\x7fELF\x02\x01"
    assert struct.unpack_from("<HH", data, 16) == (3, 183 if arm else 62)
    entry, phoff, shoff = struct.unpack_from("<QQQ", data, 24)
    phnum, _, shnum = struct.unpack_from("<HHH", data, 56)
    phdrs = [struct.unpack_from("<II6Q", data, phoff + i * 56) for i in range(phnum)]
    assert (entry == 0) == library
    if os == "android":
        assert b"libc.so\0" in data and b"__libc_init\0" in data
        assert b"libc.so.6" not in data and b"__libc_start_main" not in data
        if arm:
            assert all(p[7] >= 16384 for p in phdrs if p[0] == 1)
    bsd = {
        "dragonfly": (b"DragonFly", 600403, b"libc.so.8", b"/libexec/ld-elf.so.2"),
        "freebsd": (b"FreeBSD", 1400000, b"libc.so.7", b"/libexec/ld-elf.so.1"),
        "netbsd": (b"NetBSD", 1000000000, b"libc.so.12", b"/libexec/ld.elf_so"),
        "openbsd": (b"OpenBSD", 0, b"libc.so.104.0", b"/usr/libexec/ld.so"),
    }
    if os in bsd:
        name, version, libc, loader = bsd[os]
        assert data[7] == (9 if os == "freebsd" else 0)
        notes = []
        for p in phdrs:
            if p[0] != 4:  # PT_NOTE: records are independently padded to 4 bytes
                continue
            off, end = p[2], p[2] + p[5]
            while off < end:
                assert off + 12 <= end
                namesz, descsz, typ = struct.unpack_from("<III", data, off)
                off += 12
                vendor = data[off:off+namesz]
                off += (namesz + 3) & ~3
                desc = data[off:off+descsz]
                off += (descsz + 3) & ~3
                assert off <= end
                notes.append((vendor, typ, desc))
        assert (name+b"\0", 1, struct.pack("<I", version)) in notes, notes
        if os == "dragonfly" and not library:
            assert (b"DragonFly\0", 0x20, bytes(4)) in notes, notes
        assert libc+b"\0" in data and b"libc.so.6\0" not in data
        if os != "dragonfly" or not library:
            assert (b"_csu_finish\0" if os == "openbsd" else b"environ\0") in data
    else:
        loader = b"/system/bin/linker64" if os == "android" else b"/lib/ld-linux-aarch64.so.1"
    assert sum(p[0] == 3 for p in phdrs) == int(not library)
    if not library:
        interp = loader+b"\0"
        assert any(p[0] == 3 and data[p[2]:p[2]+p[5]] == interp for p in phdrs)
        assert any(p[0] == 1 and p[1] == 5 and p[3] <= entry < p[3]+p[5] for p in phdrs)
    secs = [struct.unpack_from("<II4QIIQQ", data, shoff + i * 64) for i in range(shnum)]
    if os == "dragonfly" and not library:
        dynsym = next(s for s in secs if s[1] == 11)
        strings = secs[dynsym[6]][4]
        symbols = {}
        for name, info, vis, sec, addr, size in struct.iter_unpack(
                "<IBBHQQ", data[dynsym[4]:dynsym[4]+dynsym[5]]):
            start = strings + name
            symbols[data[start:data.index(b"\0", start)]] = (info, sec, addr, size)
        for name in (b"_init_tls", b"_rtld_call_init", b"atexit"):
            assert symbols[name][:2] == (0x12, 0), name  # undefined global function
        for name in (b"environ", b"__progname"):
            info, sec, addr, size = symbols[name]
            assert info == 0x11 and size == 8 and sec != 0  # defined global object
            assert secs[sec][2] & 1 and secs[sec][3] <= addr <= secs[sec][3] + secs[sec][5] - 8
    dynamic = next(s for s in secs if s[1] == 6)
    strings = secs[dynamic[6]][4]
    needed = set()
    for off in range(dynamic[4], dynamic[4]+dynamic[5], 16):
        tag, value = struct.unpack_from("<QQ", data, off)
        if tag == 1:
            start = strings + value
            needed.add(data[start:data.index(b"\0", start)])
    expected = bsd[os][2] if os in bsd else (b"libc.so" if os == "android" else b"libc.so.6")
    assert expected in needed, needed
    rela = next(s for s in secs if s[1] == 4)
    assert rela[5] and rela[9] == 24
    for off in range(rela[4], rela[4]+rela[5], 24):
        assert struct.unpack_from("<I", data, off+8)[0] == (1025 if arm else 6)
    return needed


def macho(data, library):
    magic, cpu, subtype, kind, count = struct.unpack_from("<5I", data)
    assert (magic, cpu, subtype, kind) == (0xFEEDFACF, 0x100000C, 0, 6 if library else 2)
    offset = 32
    commands = {}
    for _ in range(count):
        cmd, size = struct.unpack_from("<II", data, offset)
        commands[cmd] = offset
        if cmd == 25:
            vm, length, fileoff = struct.unpack_from("<3Q", data, offset+24)
            assert (vm | length | fileoff) % 16384 == 0
        offset += size
    assert 0x1D in commands and 0x80000034 in commands
    verify_macho_hashes(data, commands[0x1D])
    if not library:
        entry = struct.unpack_from("<Q", data, commands[0x80000028]+8)[0]
        assert struct.unpack_from("<I", data, entry)[0] == 0xA9BF7BFD
    assert b"$INODE64" not in data


def verify_macho_hashes(data, signature_command):
    """Vérifie la signature ad-hoc du Mach-O même hors de macOS."""
    offset, size = struct.unpack_from("<II", data, signature_command+8)
    assert offset + size == len(data)
    magic, length, count, slot, directory = struct.unpack_from(">5I", data, offset)
    assert (magic, length, count, slot) == (0xFADE0CC0, size, 1, 0)
    assert directory >= 20 and directory < size
    start = offset + directory
    magic, length, version, flags, hashes, ident, special_slots, slots, limit = (
        struct.unpack_from(">9I", data, start))
    assert magic == 0xFADE0C02 and version >= 0x20400
    assert flags & 0x2 and special_slots == 0 and limit == offset
    assert start + length == offset + size
    hash_size, hash_type, _, log_page = struct.unpack_from("4B", data, start+36)
    assert (hash_size, hash_type, log_page) == (32, 2, 14)
    page = 1 << log_page
    assert ident < hashes <= length and b"\0" in data[start+ident:start+hashes]
    assert slots == (limit + page - 1) // page
    assert hashes + slots * hash_size == length
    for i in range(slots):
        expected = hashlib.sha256(data[i*page:min((i+1)*page, limit)]).digest()
        pos = start + hashes + i*hash_size
        assert data[pos:pos+hash_size] == expected


def pe(data, library):
    assert data[:2] == b"MZ"
    peoff = struct.unpack_from("<I", data, 60)[0]
    assert data[peoff:peoff+4] == b"PE\0\0"
    cpu, count, _, _, _, optlen, flags = struct.unpack_from("<HHIIIHH", data, peoff+4)
    assert cpu == 0xAA64 and bool(flags & 0x2000) == library
    opt = peoff+24
    assert struct.unpack_from("<H", data, opt)[0] == 0x20B
    entry = struct.unpack_from("<I", data, opt+16)[0]
    sections = [struct.unpack_from("<8sIIII", data, opt+optlen+i*40) for i in range(count)]

    def offset(rva):
        return next(pos+rva-va for _, size, va, raw, pos in sections if va <= rva < va+min(raw, size))

    assert entry % 4 == 0 and offset(entry) < len(data)
    exports, _, imports, _ = struct.unpack_from("<4I", data, opt+112)
    _, _, _, dll, iat = struct.unpack_from("<5I", data, offset(imports))
    assert data[offset(dll):].startswith(b"ucrtbase.dll\0")
    assert struct.unpack_from("<Q", data, offset(iat))[0] != 0
    assert b"__getmainargs\0" not in data and b"_configure_narrow_argv\0" in data
    if library:
        assert exports and b"clair_echelle\0" in data


check = {"macos": macho, "windows": pe}.get(os, elf)
exe = compile_target("tests/e2e/v2_sys_os.clr", "sys-"+os)
assert arch.encode()+b"\0" in exe and os.encode()+b"\0" in exe
check(exe, False)
std = compile_target("tests/std/main.clr", "std-"+os)
check(std, False)
if check is elf:
    zlib = compile_target("tests/e2e/std_json_zlib.clr", "zlib-"+target)
    expected_z = {"dragonfly": b"libz.so.3", "freebsd": b"libz.so.6", "openbsd": b"libz.so.7.2",
                  "android": b"libz.so"}.get(os, b"libz.so.1")
    assert expected_z in elf(zlib, False)
if os == "netbsd":
    for sym in (b"__opendir30", b"__readdir30", b"__clock_gettime50", b"__statvfs90"):
        assert sym+b"\0" in std
flag = {"macos": "--dylib", "windows": "--dll"}.get(os, "--so")
if os in ("android", "windows"):
    ffi = compile_target("tests/e2e/ffi_libsystem_et_pointeurs.clr", "ffi-"+os)
    check(ffi, False)
    if os == "windows":
        assert b"__stdio_common_vsprintf\0" in ffi
    else:
        assert b"libm.so\0" in ffi
check(compile_target("tests/ffi/lib.clr", "lib-"+os, flag), True)
if os == "macos" and platform.system() == "Darwin":
    for prefix in ("lib-", "sys-", "std-"):
        subprocess.run(["codesign", "--verify", root / (prefix+os)], check=True)
