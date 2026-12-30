"""Usage : python3 tests/hardening/check.py /chemin/vers/clair"""
import ctypes
import platform
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

compiler = Path(sys.argv[1]).resolve()
source = Path(__file__).with_name("elf.clr").resolve()
targets = ("x86_64-linux", "aarch64-linux", "x86_64-android", "aarch64-android",
           "x86_64-freebsd", "aarch64-freebsd", "x86_64-netbsd", "x86_64-openbsd", "x86_64-dragonfly")


def build(src, out, target, so):
    subprocess.run([compiler, "compiler", src, "-o", out, "--cible", target]
                   + (["--so"] if so else []), check=True, stdout=subprocess.DEVNULL)


def inspect(path, target, so):
    data = path.read_bytes()
    assert data[:6] == b"\x7fELF\x02\x01"
    assert struct.unpack_from("<H", data, 16)[0] == 3
    phoff, shoff = struct.unpack_from("<QQ", data, 32)
    phentsz, phnum, shentsz, shnum, names = struct.unpack_from("<5H", data, 54)
    ph = [struct.unpack_from("<II6Q", data, phoff + n * phentsz) for n in range(phnum)]
    sh = [struct.unpack_from("<II4QIIQQ", data, shoff + n * shentsz) for n in range(shnum)]
    string = sh[names][4]
    secs = {data[string+s[0]:data.index(0, string+s[0])].decode(): s for s in sh}
    loads = [p for p in ph if p[0] == 1]
    assert [p[1] for p in loads] == [4, 5, 6]
    assert [p[1] for p in ph if p[0] == 0x6474E551] == [6]  # pile RW, non X
    page = 65536 if target.startswith("aarch64") else 4096
    for prev, cur in zip(loads, loads[1:]):
        assert cur[7] == page and cur[3] % page == 0 and prev[3] + prev[6] <= cur[3]
    relro, = [p for p in ph if p[0] == 0x6474E552]
    lo, hi = relro[3], relro[3] + relro[6]
    rw = loads[-1]
    assert lo == rw[3] and lo % page == hi % page == 0 and lo < hi <= rw[3]+rw[6]
    assert relro[1] == 4 and relro[5] == relro[6] and relro[2] == rw[2]
    for name in (".got", ".dynamic"):
        addr, _, size = secs[name][3:6]
        assert size > 0 and lo <= addr < addr+size <= hi, (target, name)
    addr, _, size = secs[".data"][3:6]
    assert hi <= addr < addr+size <= rw[3]+rw[6]
    _, off, size = secs[".dynamic"][3:6]
    tags = dict(struct.iter_unpack("<QQ", data[off:off+size]))
    assert tags[30] & 8 and tags[0x6FFFFFFB] & 1  # DF_BIND_NOW, DF_1_NOW
    assert bool(tags[0x6FFFFFFB] & 0x08000000) == (not so)
    return secs, data


def verify_native_so(path, secs):
    lib = ctypes.CDLL(str(path))
    add = lib.ajouter
    add.argtypes, add.restype = [ctypes.c_int64] * 7, ctypes.c_int64
    assert add(1, 2, 3, 4, 5, 6, 7) == add(0, 0, 0, 0, 0, 0, 0) == 29
    maps = [l.split(maxsplit=5) for l in Path("/proc/self/maps").read_text().splitlines()
            if l.endswith(str(path))]
    for section, writable in ((".dynamic", False), (".got", False), (".data", True)):
        off, size = secs[section][4:6]
        for end in (off, off+size-1):
            for span, perms, fileoff, *_ in maps:
                low, high = (int(x, 16) for x in span.split("-"))
                if int(fileoff, 16) <= end < int(fileoff, 16) + high-low:
                    assert ("w" in perms) == writable and "x" not in perms
                    break
            else:
                raise AssertionError((section, end, maps))


def verify_stack_checks(secs, data):
    off, size = secs[".symtab"][4:6]
    syms = {}
    string = secs[".strtab"][4]
    for name, _, _, _, addr, _ in struct.iter_unpack("<IBBHQQ", data[off:off+size]):
        if addr:
            syms[data[string+name:data.index(0, string+name)].decode()] = addr
    tls = bytes.fromhex("64 4c 8b 1c 25 28 00 00 00")  # mov fs:[0x28],r11
    save = tls + bytes.fromhex("4c 89 5d f8")
    check = tls + bytes.fromhex("4c 8b 55 f8 4d 39 da 0f 85")
    for name, nret in (("_clair_somme", 1), ("ajouter", 2), ("_clair_principal", 3)):
        start = syms[name]
        end = min((x for x in syms.values() if x > start),
                  default=secs[".text"][3]+secs[".text"][5])
        assert data.count(save, start, end) == 1
        assert data.count(check, start, end) == nret
        pos = start
        for _ in range(nret):
            disp = data.index(check, pos, end) + len(check)
            pos = disp + 4
            assert pos + struct.unpack_from("<i", data, disp)[0] == syms["__clair_echec_garde_pile"]
    return data.index(save, syms["_clair_principal"]), len(save)


with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp).resolve()
    for target in targets:
        for so in (False, True):
            path = root / (target + (".so" if so else ""))
            build(source, path, target, so)
            secs, data = inspect(path, target, so)
            if target == "x86_64-linux":
                start, length = verify_stack_checks(secs, data)
                if platform.system() == "Linux" and platform.machine() == "x86_64" and Path("/lib64/ld-linux-x86-64.so.2").exists():
                    if so:
                        verify_native_so(path, secs)
                    else:
                        subprocess.run([path], check=True)
                        # Injection de faute dans une copie du témoin, sans
                        # débordement : initialiser son canari à 1. L’octet bas
                        # du garde de glibc est nul. Le processus doit terminer.
                        bad = root / "garde-invalide"
                        store_one = bytes.fromhex("48 c7 45 f8 01 00 00 00")
                        bad.write_bytes(data[:start] + store_one.ljust(length, b"\x90")
                                        + data[start+length:])
                        bad.chmod(0o700)
                        assert subprocess.run([bad]).returncode == 127
        print(target, "OK")
    # Régression : une GOT de plus d'une page doit être entièrement protégée.
    large = root / "grande.clr"
    large.write_text('externe "C" {\n' + "".join(f"fonc symbole_{i}()\n" for i in range(600))
                     + "}\nfonc principal() : e64 { 0 }\n", encoding="utf-8")
    build(large, root / "grande", "x86_64-linux", False)
    secs, _ = inspect(root / "grande", "x86_64-linux", False)
    assert secs[".got"][5] > 4096
    print("GOT multi-page : OK")
