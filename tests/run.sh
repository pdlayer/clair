#!/bin/sh
# Suite de tests du compilateur Clair auto-hébergé.
# Utilise uniquement le compilateur Clair auto-hébergé (par défaut build/s3/clair).

set -u

RACINE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$RACINE" || exit 1

if [ -z "${CLAIR:-}" ]; then
    CLAIR="$RACINE/build/s3/clair"
fi
case "$CLAIR" in
    /*) ;;
    *) CLAIR="$RACINE/$CLAIR" ;;
esac

if [ ! -x "$CLAIR" ]; then
    echo "Compilateur introuvable ou non exécutable : $CLAIR (utiliser make bootstrap ou définir CLAIR)" >&2
    exit 1
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/clair_tests.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

PASSES=0
ECHECS=0
HOTE=$(uname -s)
ARCH=$(uname -m)
case "$HOTE" in
    Darwin) OS_CLAIR=macos ;;
    Linux) OS_CLAIR=linux ;;
    *) echo "Suite native non adaptée à cet hôte : $HOTE" >&2; exit 1 ;;
esac
case "$ARCH" in
    arm64|aarch64) ARCH_CLAIR=aarch64 ;;
    x86_64) ARCH_CLAIR=x86_64 ;;
    *) echo "Architecture native non prise en charge : $ARCH" >&2; exit 1 ;;
esac

passer() {
    PASSES=$((PASSES + 1))
}

echouer() {
    ECHECS=$((ECHECS + 1))
    printf 'ÉCHEC : %s\n' "$1" >&2
}

# ==================== 1. Diagnostics de compilation (compile-fail) ====================
N_CF=0
for f in tests/compile_fail/*.clr; do
    N_CF=$((N_CF + 1))
    base=$(basename "$f")
    code=$(printf '%s\n' "$base" | sed -n 's/.*_\(E[0-9][0-9][0-9][0-9]\)\.clr$/\1/p')
    if [ -z "$code" ]; then
        echouer "$base : code d'erreur attendu absent du nom de fichier"
        continue
    fi
    if "$CLAIR" compiler "$f" -o "$TMP/compile_fail.bin" >"$TMP/sortie.txt" 2>&1; then
        echouer "$base : compilation réussie alors que $code était attendu"
    elif grep -Fq "Erreur [$code]" "$TMP/sortie.txt"; then
        passer
    else
        premier=$(head -n 1 "$TMP/sortie.txt")
        echouer "$base : code $code attendu, obtenu : $premier"
    fi
done
echo "compile-fail : $N_CF cas"

if python3 tests/diagnostics.py "$CLAIR" >"$TMP/diagnostics.log" 2>&1; then
    passer
else
    echouer "emplacements des diagnostics : $(tail -n 8 "$TMP/diagnostics.log")"
fi
echo "emplacements des diagnostics : 1 cas"

if python3 tests/facettes.py "$CLAIR" >"$TMP/facettes.log" 2>&1; then
    passer
else
    echouer "facettes : $(cat "$TMP/facettes.log")"
fi
cat "$TMP/facettes.log"

# ==================== 2. Tests de bout en bout (e2e) ====================
if python3 tests/contrats.py "$CLAIR" "$TMP" >"$TMP/contrats.log" 2>&1; then
    passer
else
    echouer "contrats de coût : $(tail -n 4 "$TMP/contrats.log")"
fi
echo "contrats de coût (13 cibles) : 1 cas"

N_E2E=0
for f in tests/e2e/*.clr; do
    N_E2E=$((N_E2E + 1))
    base=${f%.clr}
    attendu="$base.stdout"
    source="$f"
    set --
    case "$base" in
        tests/e2e/v2_sys_os)
            printf '%s\n%s\n' "$OS_CLAIR" "$ARCH_CLAIR" >"$TMP/os.stdout"
            attendu="$TMP/os.stdout"
            ;;
        tests/e2e/v2_const_statique_tableaux)
            sed "s/^Darwin$/$HOTE/" "$attendu" >"$TMP/utsname.stdout"
            attendu="$TMP/utsname.stdout"
            ;;
        tests/e2e/ffi_libsystem_et_pointeurs)
            # Sous macOS, libSystem fournit les fonctions mathématiques ;
            # sous Linux, il faut lier explicitement libm.
            if [ "$HOTE" = Linux ]; then set -- -l m; fi
            ;;
        tests/e2e/ffi_libz)
            # Conserver le test du chemin absolu Mach-O sur macOS et tester
            # la résolution portable de libz sur Linux.
            if [ "$HOTE" = Linux ]; then
                source="$TMP/ffi_libz.clr"
                sed 's|"/usr/lib/libz.1.dylib"|"z"|' "$f" >"$source"
            fi
            ;;
    esac
    if [ ! -f "$attendu" ]; then
        echouer "$f : fichier de sortie attendue manquant"
        continue
    fi
    binaire="$TMP/e2e_$N_E2E.bin"
    if ! "$CLAIR" compiler "$source" --std "$RACINE/std" -o "$binaire" --vérifier-mémoire "$@" >"$TMP/compilation.txt" 2>&1; then
        premier=$(head -n 1 "$TMP/compilation.txt")
        echouer "$f : échec de compilation : $premier"
        continue
    fi
    "$binaire" >"$TMP/stdout.txt" 2>"$TMP/stderr.txt"
    rc=$?
    if [ "$rc" -ne 0 ]; then
        echouer "$f : code de retour $rc (attendu 0)"
    elif [ -s "$TMP/stderr.txt" ]; then
        echouer "$f : stderr inattendu : $(head -n 1 "$TMP/stderr.txt")"
    elif ! cmp -s "$TMP/stdout.txt" "$attendu"; then
        echouer "$f : stdout différent de $attendu"
    else
        passer
    fi
done
echo "e2e : $N_E2E cas"

# ==================== 3. Paniques d'exécution ====================
N_PAN=0
for f in tests/paniques/*.clr; do
    N_PAN=$((N_PAN + 1))
    binaire="$TMP/panique_$N_PAN.bin"
    if ! "$CLAIR" compiler "$f" -o "$binaire" >"$TMP/compilation.txt" 2>&1; then
        premier=$(head -n 1 "$TMP/compilation.txt")
        echouer "$f : échec de compilation : $premier"
        continue
    fi
    "$binaire" >"$TMP/stdout.txt" 2>"$TMP/stderr.txt"
    rc=$?
    if [ "$rc" -ne 101 ]; then
        echouer "$f : code de retour $rc (attendu 101)"
        continue
    fi
    errfile=${f%.clr}.err
    if [ -f "$errfile" ]; then
        motif=$(cat "$errfile")
        if ! grep -Fq "$motif" "$TMP/stderr.txt"; then
            echouer "$f : motif '$motif' absent de stderr"
            continue
        fi
    fi
    passer
done
echo "paniques : $N_PAN cas"

# ==================== 4. Test multi-fichiers v02 (importer, Fichier, Sys) ====================
mkdir -p "$TMP/v02"
cp tests/v02/util.clr tests/v02/main.clr tests/v02/donnee.txt "$TMP/v02/"
if ! "$CLAIR" compiler "$TMP/v02/main.clr" -o "$TMP/v02/prog" --vérifier-mémoire >"$TMP/compilation.txt" 2>&1; then
    echouer "v02 : échec de compilation : $(head -n 1 "$TMP/compilation.txt")"
else
    (cd "$TMP/v02" && ./prog salut_arg) >"$TMP/stdout.txt" 2>"$TMP/stderr.txt"
    rc=$?
    if [ "$rc" -ne 0 ]; then
        echouer "v02 : code de retour $rc (attendu 0)"
    elif [ -s "$TMP/stderr.txt" ]; then
        echouer "v02 : stderr inattendu : $(head -n 1 "$TMP/stderr.txt")"
    elif ! cmp -s "$TMP/stdout.txt" tests/v02/stdout.attendu; then
        echouer "v02 : stdout différent"
    elif ! cmp -s "$TMP/v02/copie.bin" tests/v02/donnee.txt; then
        echouer "v02 : copie.bin différent de donnee.txt"
    else
        passer
    fi
fi
echo "v02 : 1 cas"

# ==================== 5. Exemple calculatrice ====================
if ! "$CLAIR" compiler examples/calculatrice.clr -o "$TMP/calculatrice" --vérifier-mémoire >"$TMP/compilation.txt" 2>&1; then
    echouer "calculatrice : échec de compilation : $(head -n 1 "$TMP/compilation.txt")"
else
    "$TMP/calculatrice" >"$TMP/stdout.txt" 2>"$TMP/stderr.txt"
    rc=$?
    if [ "$rc" -ne 0 ]; then
        echouer "calculatrice : code de retour $rc (attendu 0)"
    elif [ -s "$TMP/stderr.txt" ]; then
        echouer "calculatrice : stderr inattendu : $(head -n 1 "$TMP/stderr.txt")"
    elif ! cmp -s "$TMP/stdout.txt" tests/e2e/exemple_calculatrice.stdout; then
        echouer "calculatrice : stdout inattendu"
    else
        passer
    fi
fi
echo "calculatrice : 1 cas"

# ==================== 6. Exécutable natif, signature Mach-O sur macOS ====================
if ! "$CLAIR" compiler tests/signature.clr -o "$TMP/signature" >"$TMP/compilation.txt" 2>&1; then
    echouer "signature : échec de compilation : $(head -n 1 "$TMP/compilation.txt")"
else
    "$TMP/signature" >"$TMP/stdout.txt" 2>"$TMP/stderr.txt"
    rc=$?
    printf 'signé\n' >"$TMP/signature.attendu"
    if [ "$rc" -ne 0 ]; then
        echouer "signature : code de retour $rc (attendu 0)"
    elif ! cmp -s "$TMP/stdout.txt" "$TMP/signature.attendu"; then
        echouer "signature : stdout inattendu"
    elif [ "$HOTE" = Darwin ] && ! codesign -dv --verify "$TMP/signature" >"$TMP/codesign.txt" 2>&1; then
        echouer "signature : codesign a rejeté le Mach-O : $(head -n 1 "$TMP/codesign.txt")"
    else
        passer
    fi
fi
if [ "$HOTE" = Darwin ]; then
    echo "signature Mach-O : 1 cas"
else
    echo "exécutable ELF natif : 1 cas (signature Mach-O contrôlée ci-dessous en compilation croisée)"
fi

# ==================== 6b. FFI bidirectionnel (bibliothèque native, -L/-l, dlopen/dlsym) ====================
mkdir -p "$TMP/ffi"
LIB_DL=
if [ "$HOTE" = Linux ]; then LIB_DL="-l dl"; fi
if [ "$HOTE" = Darwin ]; then
    LIB_FFI="$TMP/ffi/libclair_ffi_test.dylib"
    set -- --dylib
else
    LIB_FFI="$TMP/ffi/libclair_ffi_test.so"
    set -- --so --soname libclair_ffi_test.so
fi
if ! "$CLAIR" compiler tests/ffi/lib.clr -o "$LIB_FFI" "$@" >"$TMP/ffi_lib.txt" 2>&1; then
    echouer "ffi native : échec de compilation de la bibliothèque : $(head -n 1 "$TMP/ffi_lib.txt")"
elif [ "$HOTE" = Darwin ] && ! codesign -dv --verify "$LIB_FFI" >"$TMP/ffi_cs.txt" 2>&1; then
    echouer "ffi native : codesign a rejeté la dylib : $(head -n 1 "$TMP/ffi_cs.txt")"
elif ! "$CLAIR" compiler tests/ffi/main_link.clr -o "$TMP/ffi/main_link" -L "$TMP/ffi" -l clair_ffi_test --vérifier-mémoire >"$TMP/ffi_link.txt" 2>&1; then
    echouer "ffi native : échec de liaison -L/-l : $(head -n 1 "$TMP/ffi_link.txt")"
elif ! "$CLAIR" compiler tests/ffi/main_dlopen.clr -o "$TMP/ffi/main_dlopen" --vérifier-mémoire $LIB_DL >"$TMP/ffi_dl.txt" 2>&1; then
    echouer "ffi native : échec de compilation dlopen : $(head -n 1 "$TMP/ffi_dl.txt")"
else
    : >"$TMP/stdout.txt"
    : >"$TMP/stderr.txt"
    "$TMP/ffi/main_link" >>"$TMP/stdout.txt" 2>>"$TMP/stderr.txt"
    rc1=$?
    "$TMP/ffi/main_dlopen" "$LIB_FFI" >>"$TMP/stdout.txt" 2>>"$TMP/stderr.txt"
    rc2=$?
    if [ "$rc1" -ne 0 ] || [ "$rc2" -ne 0 ]; then
        echouer "ffi native : codes de retour $rc1 / $rc2 (attendu 0 / 0)"
    elif [ -s "$TMP/stderr.txt" ]; then
        echouer "ffi native : stderr inattendu : $(head -n 1 "$TMP/stderr.txt")"
    elif ! cmp -s "$TMP/stdout.txt" tests/ffi/stdout.attendu; then
        echouer "ffi native : stdout inattendu"
    else
        passer
    fi
fi
echo "ffi bidirectionnel (bibliothèque native) : 1 cas"

# ==================== 6c. Cible Linux x86_64 (ELF64 PIE + .so + auto-hébergement croisé) ====================
mkdir -p "$TMP/linux"
cat >"$TMP/linux/feat.clr" <<'EOF'
externe "C" {
    fonc puts(s: Ptr[n8]) : e32
}

const TAILLE_BUF: n64 = 8
statique mut BUF_GL: [n8; TAILLE_BUF] = [0; TAILLE_BUF]

fonc principal() : e64 {
    fixe d = 10.0 m
    fixe t = 2.0 s
    afficher(d / t)
    afficher(Sys.os())
    afficher(Sys.arch())
    afficher(taille_de([n8; TAILLE_BUF]))
    BUF_GL[0] = 42
    afficher(BUF_GL[0])
    fixe p: Liste[n8] = [0xCA, 0xFE, 0x00, 0x07]
    selon p {
        [0xCA, 0xFE, v: Grand[n16]] -> afficher(v.natif())
        [..] -> afficher(0)
    }
    non_sûr {
        fixe _ = puts("ok".comme_ptr())
    }
    0
}
EOF
if ! "$CLAIR" compiler "$TMP/linux/feat.clr" -o "$TMP/linux/feat" --cible x86_64-linux --vérifier-mémoire >"$TMP/lx_feat.txt" 2>&1; then
    echouer "linux elf64 : échec feat : $(head -n 1 "$TMP/lx_feat.txt")"
elif ! "$CLAIR" compiler tests/ffi/lib.clr -o "$TMP/linux/libclair_ffi_test.so" --cible x86_64-linux --so --soname libclair_ffi_test.so >"$TMP/lx_so.txt" 2>&1; then
    echouer "linux elf64 : échec .so : $(head -n 1 "$TMP/lx_so.txt")"
elif ! "$CLAIR" compiler tests/ffi/main_link.clr -o "$TMP/linux/main_link" --cible x86_64-linux -L "$TMP/linux" -l clair_ffi_test --vérifier-mémoire >"$TMP/lx_link.txt" 2>&1; then
    echouer "linux elf64 : échec main_link : $(head -n 1 "$TMP/lx_link.txt")"
elif ! "$CLAIR" compiler src/principal.clr -o "$TMP/linux/clair-linux" --cible x86_64-linux >"$TMP/lx_self.txt" 2>&1; then
    echouer "linux elf64 : échec auto-hébergement croisé clair-linux : $(head -n 1 "$TMP/lx_self.txt")"
elif ! python3 - "$TMP/linux/feat" "$TMP/linux/libclair_ffi_test.so" "$TMP/linux/main_link" "$TMP/linux/clair-linux" >"$TMP/lx_verify.txt" 2>&1 <<'PYEOF'
import struct, sys

def sysv_hash(s: bytes) -> int:
    h = 0
    for b in s:
        h = ((h << 4) + b) & 0xFFFFFFFF
        g = h & 0xF0000000
        if g:
            h ^= g >> 24
        h &= ~g & 0xFFFFFFFF
    return h

def cstr(buf: bytes, off: int) -> bytes:
    end = buf.index(b"\x00", off)
    return buf[off:end]

def parse_elf(path: str, is_so: bool, expect_needed, expect_soname=None, expect_runpath=None, check_self=False):
    data = open(path, "rb").read()
    assert data[:4] == b"\x7fELF", f"{path}: bad magic"
    assert data[4] == 2 and data[5] == 1 and data[6] == 1, f"{path}: bad e_ident"
    e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHIQQQIHHHHHH", data, 16)
    assert e_type == 3, f"{path}: expected ET_DYN(3), got {e_type}"
    assert e_machine == 62, f"{path}: expected EM_X86_64(62), got {e_machine}"
    assert e_ehsize == 64 and e_phentsize == 56 and e_shentsize == 64, f"{path}: bad header sizes"

    phdrs = [struct.unpack_from("<IIQQQQQQ", data, e_phoff + i * 56) for i in range(e_phnum)]
    loads = []
    has_interp = False
    for p_type, p_flags, p_off, p_vaddr, p_paddr, p_filesz, p_memsz, p_align in phdrs:
        if p_type == 1:
            assert p_align == 0x1000, f"{path}: bad PT_LOAD align {hex(p_align)}"
            assert p_off % 0x1000 == p_vaddr % 0x1000, f"{path}: unaligned PT_LOAD"
            assert p_flags in (4, 5, 6), f"{path}: non-W^X PT_LOAD flags {p_flags}"
            assert p_off + p_filesz <= len(data), f"{path}: PT_LOAD past EOF"
            loads.append((p_off, p_off + p_filesz, p_flags))
        elif p_type == 3:
            has_interp = True
            interp = data[p_off:p_off + p_filesz]
            assert interp == b"/lib64/ld-linux-x86-64.so.2\x00", f"{path}: bad interp {interp!r}"
    assert has_interp == (not is_so), f"{path}: PT_INTERP mismatch (has={has_interp}, is_so={is_so})"
    assert len(loads) == 3, f"{path}: expected 3 PT_LOAD, got {len(loads)}"
    loads.sort()
    for a, b in zip(loads, loads[1:]):
        assert a[1] <= b[0], f"{path}: overlapping PT_LOAD {a} {b}"

    shdrs = [struct.unpack_from("<IIQQQQIIQQ", data, e_shoff + i * 64) for i in range(e_shnum)]
    shstr_off = shdrs[e_shstrndx][4]
    secs = {}
    for sh in shdrs:
        name = cstr(data, shstr_off + sh[0]).decode()
        secs[name] = sh

    for req in (".hash", ".dynsym", ".dynstr", ".rela.dyn", ".rodata", ".text", ".dynamic", ".got", ".data", ".symtab", ".strtab", ".shstrtab"):
        assert req in secs, f"{path}: missing section {req}"

    dynstr_off, dynstr_sz = secs[".dynstr"][4], secs[".dynstr"][5]
    dynsym_off, dynsym_sz = secs[".dynsym"][4], secs[".dynsym"][5]
    dyn_off, dyn_sz = secs[".dynamic"][4], secs[".dynamic"][5]
    hash_off, hash_sz = secs[".hash"][4], secs[".hash"][5]
    rela_off, rela_sz = secs[".rela.dyn"][4], secs[".rela.dyn"][5]
    got_addr, got_sz = secs[".got"][3], secs[".got"][5]
    text_addr, text_off, text_sz = secs[".text"][3], secs[".text"][4], secs[".text"][5]
    ro_off, ro_sz = secs[".rodata"][4], secs[".rodata"][5]
    sym_off, sym_sz = secs[".symtab"][4], secs[".symtab"][5]
    str_off = secs[".strtab"][4]

    dyn = {}
    needed = []
    for pos in range(dyn_off, dyn_off + dyn_sz, 16):
        tag, val = struct.unpack_from("<QQ", data, pos)
        if tag == 0:
            break
        if tag == 1:
            needed.append(cstr(data, dynstr_off + val).decode())
        else:
            dyn[tag] = val
    for lib in expect_needed:
        assert lib in needed, f"{path}: missing DT_NEEDED {lib}, got {needed}"
    if expect_soname is not None:
        assert cstr(data, dynstr_off + dyn[14]).decode() == expect_soname, f"{path}: bad DT_SONAME"
    if expect_runpath is not None:
        assert cstr(data, dynstr_off + dyn[29]).decode() == expect_runpath, f"{path}: bad DT_RUNPATH"
    assert dyn.get(30) == 0x8, f"{path}: bad DT_FLAGS"
    assert dyn.get(0x6FFFFFFB) == (0x1 if is_so else 0x08000001), f"{path}: bad DT_FLAGS_1"

    nbucket, nchain = struct.unpack_from("<II", data, hash_off)
    buckets = struct.unpack_from(f"<{nbucket}I", data, hash_off + 8)
    chains = struct.unpack_from(f"<{nchain}I", data, hash_off + 8 + 4 * nbucket)
    dynsyms = []
    for i in range(dynsym_sz // 24):
        st_name, st_info, st_other, st_shndx, st_val, st_size = struct.unpack_from("<IBBHQQ", data, dynsym_off + i * 24)
        name = cstr(data, dynstr_off + st_name) if st_name else b""
        dynsyms.append((name, st_info, st_shndx, st_val))
        if name:
            assert not name.startswith(b"_") or name == b"__libc_start_main", f"{path}: unexpected leading _ on {name!r}"

    def hash_lookup(sym_name: bytes):
        idx = buckets[sysv_hash(sym_name) % nbucket]
        seen = 0
        while idx != 0:
            seen += 1
            assert seen <= nchain, f"{path}: cycle in DT_HASH"
            if dynsyms[idx][0] == sym_name:
                return idx
            idx = chains[idx]
        return None

    for i, (name, st_info, st_shndx, st_val) in enumerate(dynsyms):
        if i == 0:
            continue
        assert hash_lookup(name) == i, f"{path}: DT_HASH lookup failed for {name!r}"
        if st_shndx != 0:
            assert text_addr <= st_val < text_addr + text_sz, f"{path}: export {name!r} outside .text"

    sym_by_got = {}
    for pos in range(rela_off, rela_off + rela_sz, 24):
        r_off, r_info, r_add = struct.unpack_from("<QQQ", data, pos)
        sym_idx, r_type = r_info >> 32, r_info & 0xFFFFFFFF
        assert r_type == 6, f"{path}: expected R_X86_64_GLOB_DAT(6), got {r_type}"
        assert got_addr <= r_off < got_addr + got_sz, f"{path}: rela target outside .got"
        assert dynsyms[sym_idx][2] == 0, f"{path}: rela sym not SHN_UNDEF"
        sym_by_got[r_off] = dynsyms[sym_idx][0].decode()

    symtab = {}
    for pos in range(sym_off, sym_off + sym_sz, 24):
        st_name, st_info, st_other, st_shndx, st_val, st_size = struct.unpack_from("<IBBHQQ", data, pos)
        if st_name:
            symtab[cstr(data, str_off + st_name).decode()] = st_val

    if not is_so:
        assert e_entry == symtab["_start"], f"{path}: e_entry != _start"
        assert text_addr <= e_entry < text_addr + text_sz, f"{path}: e_entry outside .text"
        # Scan _start machine code: lea rdi, [rip+disp32] (48 8d 3d) and call [rip+disp32] (ff 15)
        start_file = e_entry
        sb = data[start_file:start_file + 64]
        lea_pos = sb.index(b"\x48\x8d\x3d")
        lea_disp = struct.unpack_from("<i", sb, lea_pos + 3)[0]
        lea_target = (start_file + lea_pos + 7) + lea_disp
        assert lea_target == symtab["main"], f"{path}: _start lea rdi target {hex(lea_target)} != main {hex(symtab['main'])}"
        call_pos = sb.index(b"\xff\x15")
        call_disp = struct.unpack_from("<i", sb, call_pos + 2)[0]
        call_target = (start_file + call_pos + 6) + call_disp
        assert sym_by_got.get(call_target) == "__libc_start_main", f"{path}: _start call target not __libc_start_main"
    else:
        assert e_entry == 0, f"{path}: .so should have e_entry=0"

    if check_self:
        ro = data[ro_off:ro_off + ro_sz]
        assert b"linux\x00" in ro, f"{path}: missing 'linux\\0' in .rodata"
        fe = symtab["__clair_fichier_ecrire_exec"]
        fb = data[fe:fe + 256]
        # mov esi, 0x241 => 48 c7 c6 41 02 00 00 (encodeur mov_ri64)
        assert b"\x48\xc7\xc6\x41\x02\x00\x00" in fb or b"\xbe\x41\x02\x00\x00" in fb, f"{path}: missing Linux O_WRONLY|O_CREAT|O_TRUNC (0x241)"

    return needed, dynsyms

feat_p, so_p, link_p, self_p = sys.argv[1:5]
parse_elf(feat_p, False, ["libc.so.6"])
_, so_syms = parse_elf(so_p, True, ["libc.so.6"], expect_soname="libclair_ffi_test.so")
assert any(s[2] != 0 for s in so_syms[1:]), "libclair_ffi_test.so has no exported functions"
import os
parse_elf(link_p, False, ["libc.so.6", "libclair_ffi_test.so"], expect_runpath=os.path.dirname(link_p))
parse_elf(self_p, False, ["libc.so.6"], check_self=True)
print("ELF64_VERIFIED_OK")
PYEOF
then
    echouer "linux elf64 : validation Python échouée : $(tail -n 1 "$TMP/lx_verify.txt")"
else
    passer
fi
echo "cible Linux x86_64 (ELF64) : 1 cas"

# ==================== 6d. Cible FreeBSD x86_64 (ELF64 PIE + .so + auto-hébergement croisé) ====================
mkdir -p "$TMP/freebsd"
if ! "$CLAIR" compiler "$TMP/linux/feat.clr" -o "$TMP/freebsd/feat" --cible x86_64-freebsd --vérifier-mémoire >"$TMP/fb_feat.txt" 2>&1; then
    echouer "freebsd elf64 : échec feat : $(head -n 1 "$TMP/fb_feat.txt")"
elif ! "$CLAIR" compiler tests/ffi/lib.clr -o "$TMP/freebsd/libclair_ffi_test.so" --cible x86_64-freebsd --so --soname libclair_ffi_test.so >"$TMP/fb_so.txt" 2>&1; then
    echouer "freebsd elf64 : échec .so : $(head -n 1 "$TMP/fb_so.txt")"
elif ! "$CLAIR" compiler tests/ffi/main_link.clr -o "$TMP/freebsd/main_link" --cible x86_64-freebsd -L "$TMP/freebsd" -l clair_ffi_test --vérifier-mémoire >"$TMP/fb_link.txt" 2>&1; then
    echouer "freebsd elf64 : échec main_link : $(head -n 1 "$TMP/fb_link.txt")"
elif ! "$CLAIR" compiler src/principal.clr -o "$TMP/freebsd/clair-freebsd" --cible x86_64-freebsd >"$TMP/fb_self.txt" 2>&1; then
    echouer "freebsd elf64 : échec auto-hébergement croisé clair-freebsd : $(head -n 1 "$TMP/fb_self.txt")"
elif ! python3 - "$TMP/freebsd/feat" "$TMP/freebsd/libclair_ffi_test.so" "$TMP/freebsd/main_link" "$TMP/freebsd/clair-freebsd" >"$TMP/fb_verify.txt" 2>&1 <<'PYEOF'
import struct, sys

def sysv_hash(s: bytes) -> int:
    h = 0
    for b in s:
        h = ((h << 4) + b) & 0xFFFFFFFF
        g = h & 0xF0000000
        if g:
            h ^= g >> 24
        h &= ~g & 0xFFFFFFFF
    return h

def cstr(buf: bytes, off: int) -> bytes:
    end = buf.index(b"\x00", off)
    return buf[off:end]

def parse_fbsd_elf(path: str, is_so: bool, expect_needed, expect_soname=None, expect_runpath=None, check_self=False):
    data = open(path, "rb").read()
    assert data[:4] == b"\x7fELF", f"{path}: bad magic"
    assert data[4] == 2 and data[5] == 1 and data[6] == 1, f"{path}: bad e_ident"
    assert data[7] == 9, f"{path}: expected EI_OSABI=9 (FreeBSD), got {data[7]}"
    e_type, e_machine, e_version, e_entry, e_phoff, e_shoff, e_flags, e_ehsize, e_phentsize, e_phnum, e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHIQQQIHHHHHH", data, 16)
    assert e_type == 3 and e_machine == 62, f"{path}: bad type/machine {e_type}/{e_machine}"
    assert e_ehsize == 64 and e_phentsize == 56 and e_shentsize == 64

    phdrs = [struct.unpack_from("<IIQQQQQQ", data, e_phoff + i * 56) for i in range(e_phnum)]
    loads = []
    has_interp = False
    has_note = False
    for p_type, p_flags, p_off, p_vaddr, p_paddr, p_filesz, p_memsz, p_align in phdrs:
        if p_type == 1:
            assert p_align == 0x1000 and p_flags in (4, 5, 6)
            assert p_off % 0x1000 == p_vaddr % 0x1000
            assert p_off + p_filesz <= len(data)
            loads.append((p_off, p_off + p_filesz, p_flags))
        elif p_type == 3:
            has_interp = True
            interp = data[p_off:p_off + p_filesz]
            assert interp == b"/libexec/ld-elf.so.1\x00", f"{path}: bad interp {interp!r}"
        elif p_type == 4:
            has_note = True
            namesz, descsz, ntype = struct.unpack_from("<III", data, p_off)
            assert namesz == 8 and descsz == 4 and ntype == 1
            assert data[p_off + 12:p_off + 20] == b"FreeBSD\x00"
            abi_ver = struct.unpack_from("<I", data, p_off + 20)[0]
            assert abi_ver == 1400000, f"{path}: unexpected ABI tag {abi_ver}"
    assert has_interp == (not is_so)
    assert has_note, f"{path}: missing FreeBSD PT_NOTE"
    assert len(loads) == 3
    loads.sort()
    for a, b in zip(loads, loads[1:]):
        assert a[1] <= b[0]

    shdrs = [struct.unpack_from("<IIQQQQIIQQ", data, e_shoff + i * 64) for i in range(e_shnum)]
    shstr_off = shdrs[e_shstrndx][4]
    secs = {cstr(data, shstr_off + sh[0]).decode(): sh for sh in shdrs}
    for req in (".note.tag", ".hash", ".dynsym", ".dynstr", ".rela.dyn", ".rodata", ".text", ".dynamic", ".got", ".data", ".symtab", ".strtab", ".shstrtab"):
        assert req in secs, f"{path}: missing section {req}"

    dynstr_off = secs[".dynstr"][4]
    dynsym_off, dynsym_sz = secs[".dynsym"][4], secs[".dynsym"][5]
    dyn_off, dyn_sz = secs[".dynamic"][4], secs[".dynamic"][5]
    hash_off = secs[".hash"][4]
    ro_off, ro_sz = secs[".rodata"][4], secs[".rodata"][5]
    text_addr, text_off, text_sz = secs[".text"][3], secs[".text"][4], secs[".text"][5]

    dyn = {}
    needed = []
    for pos in range(dyn_off, dyn_off + dyn_sz, 16):
        tag, val = struct.unpack_from("<QQ", data, pos)
        if tag == 0: break
        if tag == 1: needed.append(cstr(data, dynstr_off + val).decode())
        else: dyn[tag] = val
    for n in expect_needed:
        assert n in needed, f"{path}: missing DT_NEEDED {n} in {needed}"
    assert "libc.so.6" not in needed, f"{path}: Linux libc.so.6 leaked into FreeBSD binary"
    if expect_soname is not None:
        assert cstr(data, dynstr_off + dyn[14]).decode() == expect_soname
    if expect_runpath is not None:
        assert cstr(data, dynstr_off + dyn[29]).decode() == expect_runpath

    dynsyms = []
    for pos in range(dynsym_off, dynsym_off + dynsym_sz, 24):
        st_name, st_info, st_other, st_shndx, st_val, st_sz = struct.unpack_from("<IBBHQQ", data, pos)
        dynsyms.append((cstr(data, dynstr_off + st_name).decode() if st_name else "", st_info, st_shndx, st_val))
    imp_names = {s[0] for s in dynsyms if s[0] and s[2] == 0}
    exp_names = {s[0] for s in dynsyms if s[0] and s[2] != 0}
    assert "__libc_start_main" not in imp_names, f"{path}: Linux __libc_start_main leaked into FreeBSD"
    if not is_so:
        assert "environ" in imp_names, f"{path}: missing FreeBSD environ import"
        for nm, info, shndx, _ in dynsyms:
            if nm == "environ":
                assert info == 0x11, f"{path}: environ st_info={hex(info)}, expected 0x11"
        assert text_addr <= e_entry < text_addr + text_sz
    else:
        assert {"additionner_c", "clair_echelle", "incrementer_ptr_c"} <= exp_names

    nbucket, nchain = struct.unpack_from("<II", data, hash_off)
    buckets = struct.unpack_from(f"<{nbucket}I", data, hash_off + 8)
    chains = struct.unpack_from(f"<{nchain}I", data, hash_off + 8 + nbucket * 4)
    for target in (exp_names if is_so else {"malloc", "environ"}):
        idx = buckets[sysv_hash(target.encode()) % nbucket]
        found = False
        while idx != 0:
            if dynsyms[idx][0] == target:
                found = True; break
            idx = chains[idx]
        assert found, f"{path}: symbol {target} not found via DT_HASH"

    ro_bytes = data[ro_off:ro_off + ro_sz]
    if check_self:
        assert b"freebsd" in ro_bytes and b"ELF64 x86_64 FreeBSD" in ro_bytes
    else:
        if not is_so and "puts" in imp_names:
            assert b"freebsd\x00" in ro_bytes

parse_fbsd_elf(sys.argv[1], False, ["libc.so.7"])
parse_fbsd_elf(sys.argv[2], True, ["libc.so.7"], expect_soname="libclair_ffi_test.so")
parse_fbsd_elf(sys.argv[3], False, ["libclair_ffi_test.so", "libc.so.7"], expect_runpath=sys.argv[3].rsplit("/", 1)[0])
parse_fbsd_elf(sys.argv[4], False, ["libc.so.7"], check_self=True)
print("FREEBSD_ELF64_VERIFIED_OK")
PYEOF
then
    echouer "freebsd elf64 : validation Python échouée : $(tail -n 1 "$TMP/fb_verify.txt")"
else
    passer
fi
echo "cible FreeBSD x86_64 (ELF64) : 1 cas"

# ==================== 6e. Cible Windows x86_64 (PE32+ .exe + .dll + auto-hébergement croisé) ====================
mkdir -p "$TMP/windows"
if ! "$CLAIR" compiler "$TMP/linux/feat.clr" -o "$TMP/windows/feat.exe" --cible x86_64-windows --vérifier-mémoire >"$TMP/win_feat.txt" 2>&1; then
    echouer "windows pe32+ : échec feat.exe : $(head -n 1 "$TMP/win_feat.txt")"
elif ! "$CLAIR" compiler tests/ffi/lib.clr -o "$TMP/windows/clair_ffi_test.dll" --cible x86_64-windows --dll >"$TMP/win_dll.txt" 2>&1; then
    echouer "windows pe32+ : échec .dll : $(head -n 1 "$TMP/win_dll.txt")"
elif ! "$CLAIR" compiler tests/ffi/main_link.clr -o "$TMP/windows/main_link.exe" --cible x86_64-windows -L "$TMP/windows" -l clair_ffi_test --vérifier-mémoire >"$TMP/win_link.txt" 2>&1; then
    echouer "windows pe32+ : échec main_link.exe : $(head -n 1 "$TMP/win_link.txt")"
elif ! "$CLAIR" compiler src/principal.clr -o "$TMP/windows/clair-windows.exe" --cible x86_64-windows >"$TMP/win_self.txt" 2>&1; then
    echouer "windows pe32+ : échec auto-hébergement croisé clair-windows.exe : $(head -n 1 "$TMP/win_self.txt")"
elif ! python3 - "$TMP/windows/feat.exe" "$TMP/windows/clair_ffi_test.dll" "$TMP/windows/main_link.exe" "$TMP/windows/clair-windows.exe" >"$TMP/win_verify.txt" 2>&1 <<'PYEOF'
import struct, sys

def cstr(buf: bytes, off: int) -> bytes:
    end = buf.index(b"\x00", off)
    return buf[off:end]

def parse_pe(path: str, is_dll: bool, expect_dlls, expect_exports=None, check_self=False, expect_win_str=False):
    data = open(path, "rb").read()
    assert data[:2] == b"MZ", f"{path}: bad DOS magic"
    e_lfanew = struct.unpack_from("<I", data, 0x3C)[0]
    assert e_lfanew == 0x80, f"{path}: expected e_lfanew=0x80, got {hex(e_lfanew)}"
    assert data[0x80:0x84] == b"PE\x00\x00", f"{path}: bad PE signature"

    machine, nsects, _, _, _, opt_sz, chars = struct.unpack_from("<HHIIIHH", data, 0x84)
    assert machine == 0x8664, f"{path}: expected AMD64(0x8664), got {hex(machine)}"
    assert nsects == 3 and opt_sz == 240
    expected_chars = 0x2022 if is_dll else 0x0022
    assert chars == expected_chars, f"{path}: expected chars {hex(expected_chars)}, got {hex(chars)}"

    opt_off = 0x98
    magic = struct.unpack_from("<H", data, opt_off)[0]
    assert magic == 0x020B, f"{path}: expected PE32+(0x020B), got {hex(magic)}"
    entry_rva = struct.unpack_from("<I", data, opt_off + 16)[0]
    image_base = struct.unpack_from("<Q", data, opt_off + 24)[0]
    assert image_base == (0x180000000 if is_dll else 0x140000000)
    sect_align, file_align = struct.unpack_from("<II", data, opt_off + 32)
    assert sect_align == 0x1000 and file_align == 0x200
    size_of_image, size_of_headers = struct.unpack_from("<II", data, opt_off + 56)
    assert size_of_headers == 0x200
    subsys, dll_chars = struct.unpack_from("<HH", data, opt_off + 68)
    assert subsys == 3 and dll_chars == 0x0160
    ndirs = struct.unpack_from("<I", data, opt_off + 108)[0]
    assert ndirs == 16
    dirs = [struct.unpack_from("<II", data, opt_off + 112 + i * 8) for i in range(16)]

    sects = []
    sec_map = {}
    for i in range(nsects):
        off = opt_off + opt_sz + i * 40
        raw_name, vsize, vaddr, raw_sz, raw_ptr, _, _, _, _, schars = struct.unpack_from("<8sIIIIIIHHI", data, off)
        name = raw_name.rstrip(b"\x00").decode()
        assert raw_ptr % 0x200 == 0 and raw_sz % 0x200 == 0 and vaddr % 0x1000 == 0
        assert raw_ptr + raw_sz <= len(data)
        sects.append((name, vaddr, vsize, raw_ptr, raw_sz, schars))
        sec_map[name] = (vaddr, vsize, raw_ptr, raw_sz, schars)

    assert [s[0] for s in sects] == [".text", ".rdata", ".data"]
    assert sec_map[".text"][4] == 0x60000020
    assert sec_map[".rdata"][4] == 0x40000040
    assert sec_map[".data"][4] == 0xC0000040
    for a, b in zip(sects, sects[1:]):
        assert a[1] + a[2] <= b[1], f"{path}: overlapping VAs"
        assert a[3] + a[4] <= b[3], f"{path}: overlapping raw offsets"
    tv, tvsz, _, _, _ = sec_map[".text"]
    assert tv <= entry_rva < tv + tvsz, f"{path}: entry RVA {hex(entry_rva)} outside .text"
    assert size_of_image == ((sec_map[".data"][0] + sec_map[".data"][1] + 0xFFF) & ~0xFFF)

    def rva_to_off(rva: int) -> int:
        for _, vaddr, vsize, raw_ptr, raw_sz, _ in sects:
            if vaddr <= rva < vaddr + max(vsize, raw_sz):
                return raw_ptr + (rva - vaddr)
        raise AssertionError(f"{path}: unmapped RVA {hex(rva)}")

    # Parse Import Directory
    imp_rva, imp_sz = dirs[1]
    assert imp_rva != 0 and imp_sz >= 40
    imp_off = rva_to_off(imp_rva)
    imported_dlls = {}
    pos = imp_off
    while True:
        ilt_rva, _, _, name_rva, iat_rva = struct.unpack_from("<IIIII", data, pos)
        if ilt_rva == 0 and name_rva == 0 and iat_rva == 0:
            break
        dll = cstr(data, rva_to_off(name_rva)).decode()
        syms = []
        ilt_pos = rva_to_off(ilt_rva)
        iat_pos = rva_to_off(iat_rva)
        while True:
            t_ilt = struct.unpack_from("<Q", data, ilt_pos)[0]
            t_iat = struct.unpack_from("<Q", data, iat_pos)[0]
            assert t_ilt == t_iat, f"{path}: ILT/IAT mismatch for {dll}"
            if t_ilt == 0:
                break
            syms.append(cstr(data, rva_to_off(t_ilt) + 2).decode())
            ilt_pos += 8
            iat_pos += 8
        imported_dlls[dll] = syms
        pos += 20
    for d in expect_dlls:
        assert d in imported_dlls, f"{path}: missing imported DLL {d} in {list(imported_dlls)}"
    assert "msvcrt.dll" in imported_dlls
    assert "__getmainargs" in imported_dlls["msvcrt.dll"] or is_dll

    # Parse Export Directory
    if expect_exports is not None:
        exp_rva, exp_sz = dirs[0]
        assert exp_rva != 0 and exp_sz > 40
        eoff = rva_to_off(exp_rva)
        ch, ts, mj, mn, name_rva, base, nfuncs, nnames, a_funcs, a_names, a_ords = struct.unpack_from("<IIHHIIIIIII", data, eoff)
        assert nfuncs == nnames == len(expect_exports) and base == 1
        names = [cstr(data, rva_to_off(struct.unpack_from("<I", data, rva_to_off(a_names) + i * 4)[0])).decode() for i in range(nnames)]
        assert names == sorted(names), f"{path}: exports not ASCII-sorted: {names}"
        assert set(names) == set(expect_exports), f"{path}: exports mismatch {names}"
        for i in range(nfuncs):
            frva = struct.unpack_from("<I", data, rva_to_off(a_funcs) + i * 4)[0]
            ordv = struct.unpack_from("<H", data, rva_to_off(a_ords) + i * 2)[0]
            assert ordv == i and tv <= frva < tv + tvsz

    rdata_bytes = data[sec_map[".rdata"][2]:sec_map[".rdata"][2] + sec_map[".rdata"][3]]
    if check_self:
        assert b"PE32+ x86_64 exe" in rdata_bytes and b"windows" in rdata_bytes
    if expect_win_str:
        assert b"windows\x00" in rdata_bytes

parse_pe(sys.argv[1], False, ["msvcrt.dll"], expect_win_str=True)
parse_pe(sys.argv[2], True, ["msvcrt.dll"], expect_exports=["additionner_c", "clair_echelle", "incrementer_ptr_c"])
parse_pe(sys.argv[3], False, ["msvcrt.dll", "clair_ffi_test.dll"])
parse_pe(sys.argv[4], False, ["msvcrt.dll"], check_self=True)
print("WINDOWS_PE64_VERIFIED_OK")
PYEOF
then
    echouer "windows pe32+ : validation Python échouée : $(tail -n 1 "$TMP/win_verify.txt")"
else
    passer
fi
echo "cible Windows x86_64 (PE32+) : 1 cas"

# La bibliothèque doit aussi fonctionner depuis un dossier de travail indépendant.
mkdir -p "$TMP/std-test"
cp tests/std/main.clr "$TMP/std-test/main.clr"
if ! (
    cd "$TMP/std-test" &&
    "$CLAIR" vérifier main.clr --std "$RACINE/std" &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o essai --vérifier-mémoire &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o essai.elf --cible x86_64-linux &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o essai.fbsd --cible x86_64-freebsd &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o essai.exe --cible x86_64-windows &&
    python3 -c 'print("a"*8192+"Z", end="")' | env CLAIR_TEST=é VIDE= ./essai >sortie 2>erreurs &&
    [ ! -s erreurs ] && [ "$(cat sortie)" = ok ] && [ ! -x test.bin ]
) >"$TMP/std.log" 2>&1; then
    echouer "std : $(cat "$TMP/std.log" "$TMP/std-test/erreurs" 2>/dev/null)"
else
    passer
fi
echo "std (fichiers, flux, environnement) : 1 cas"

# Vérification complète de std/std.clr (dossiers, liens, écrire_fichier, terminal, disque, macOS + Linux)
mkdir -p "$TMP/std-all/sous"
ln -s "$TMP/std-all/sous" "$TMP/std-all/lien"
cat >"$TMP/std-all/main.clr" <<'EOF'
importer "std/std.clr"

fonc principal() : e64 {
    essayer écrire_fichier("note.txt", "salut")
    fixe lu = essayer lire_fichier("note.txt")
    si lu != "salut" { rendre 1 }
    si non est_dossier("sous") { rendre 2 }
    si est_dossier("note.txt") { rendre 3 }
    fixe liste = essayer lister_dossier(".")
    var vu = ❌
    pour nom dans liste {
        si nom == "note.txt" { vu = ✅ }
    }
    si non vu { rendre 4 }
    selon dossier_courant() {
        Présent(cwd) -> si cwd.est_vide() { rendre 5 }
        _ -> rendre 6
    }
    selon lire_lien("lien") {
        Présent(cible) -> si cible.est_vide() { rendre 7 }
        _ -> rendre 8
    }
    dormir_ms(1)
    fixe octs: Liste[n8] = [111, 107, 10]
    si écrire_stdout(octs) != 3 { rendre 9 }
    selon coeurs_cpu() {
        Présent(n) -> si n == 0 { rendre 10 }
        _ -> rendre 11
    }
    selon disque("/") {
        Présent(d) -> si d.total == 0 { rendre 12 }
        _ -> rendre 13
    }
    0
}
EOF
if ! (
    cd "$TMP/std-all" &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o std_all --vérifier-mémoire &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o std_all.elf --cible x86_64-linux &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o std_all.fbsd --cible x86_64-freebsd &&
    "$CLAIR" compiler main.clr --std "$RACINE/std" -o std_all.exe --cible x86_64-windows &&
    LC_ALL=C grep -aFq 'libc.so.7' std_all.fbsd &&
    LC_ALL=C grep -aFq 'hw.physmem' std_all.fbsd &&
    LC_ALL=C grep -aFq 'kernel32.dll' std_all.exe &&
    LC_ALL=C grep -aFq 'GetSystemInfo' std_all.exe &&
    LC_ALL=C grep -aFq 'FindFirstFileA' std_all.exe &&
    "$CLAIR" compiler "$RACINE/tests/e2e/std_json_zlib.clr" --std "$RACINE/std" -o std_jz.elf --cible x86_64-linux &&
    "$CLAIR" compiler "$RACINE/tests/e2e/std_json_zlib.clr" --std "$RACINE/std" -o std_jz.fbsd --cible x86_64-freebsd &&
    "$CLAIR" compiler "$RACINE/tests/e2e/std_json_zlib.clr" --std "$RACINE/std" -o std_jz.exe --cible x86_64-windows &&
    LC_ALL=C grep -aFq 'libz.so.1' std_jz.elf &&
    LC_ALL=C grep -aFq 'libz.so.6' std_jz.fbsd &&
    LC_ALL=C grep -aFq 'zlib1.dll' std_jz.exe &&
    ./std_all >sortie 2>erreurs &&
    [ ! -s erreurs ] && [ "$(cat sortie)" = ok ]
) >"$TMP/std_all.log" 2>&1; then
    echouer "std complet : $(cat "$TMP/std_all.log" "$TMP/std-all/erreurs" 2>/dev/null)"
else
    passer
fi
echo "std complet (std.clr, macOS + Linux + FreeBSD + Windows) : 1 cas"

for plateforme in aarch64-linux aarch64-macos aarch64-android aarch64-windows aarch64-freebsd x86_64-android x86_64-netbsd x86_64-openbsd x86_64-dragonfly; do
    if python3 tests/targets.py "$CLAIR" "$TMP" "$plateforme" >"$TMP/targets.log" 2>&1; then
        passer
    else
        echouer "$plateforme : $(tail -n 6 "$TMP/targets.log")"
    fi
done
echo "Cibles croisées AArch64 et x86_64 : 9 cas"
if [ "$HOTE" != Darwin ]; then
    echo "Contrôle externe codesign : 3 validations croisées non exécutées (hôte non macOS) ; le contrôle SHA-256 des Mach-O est inclus dans les tests Python."
fi

# ==================== 7. Auto-hébergement: point fixe ====================
BOOT="$TMP/bootstrap"
mkdir -p "$BOOT/s1" "$BOOT/s2" "$BOOT/s3"
if ! "$CLAIR" compiler src/principal.clr -o "$BOOT/s1/clair" >"$TMP/boot1.txt" 2>&1; then
    echouer "bootstrap : échec clair1 : $(head -n 1 "$TMP/boot1.txt")"
elif ! "$BOOT/s1/clair" compiler src/principal.clr -o "$BOOT/s2/clair" >"$TMP/boot2.txt" 2>&1; then
    echouer "bootstrap : échec clair2 : $(head -n 1 "$TMP/boot2.txt")"
elif ! "$BOOT/s2/clair" compiler src/principal.clr -o "$BOOT/s3/clair" >"$TMP/boot3.txt" 2>&1; then
    echouer "bootstrap : échec clair3 : $(head -n 1 "$TMP/boot3.txt")"
elif ! cmp -s "$BOOT/s2/clair" "$BOOT/s3/clair"; then
    echouer "bootstrap : clair2 != clair3 (point fixe non atteint)"
else
    printf 'fonc principal() : e64 { afficher("ok")\n 0 }\n' >"$TMP/repro.clr"
    if ! "$BOOT/s3/clair" vérifier "$TMP/repro.clr" >"$TMP/repro.txt" 2>&1; then
        echouer "bootstrap : échec de vérification par clair3 : $(head -n 1 "$TMP/repro.txt")"
    else
        passer
    fi
fi
echo "auto-hébergement (point fixe) : 1 cas"

TOTAL=$((PASSES + ECHECS))
echo
if [ "$ECHECS" -eq 0 ]; then
    printf 'Tous les tests sont passés : %d/%d\n' "$PASSES" "$TOTAL"
    exit 0
else
    printf 'Échecs : %d sur %d\n' "$ECHECS" "$TOTAL" >&2
    exit 1
fi
