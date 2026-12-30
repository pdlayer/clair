"""Contrats de coût dans les deux modes et sur toutes les cibles."""
from pathlib import Path
import subprocess
import sys

compiler, directory = sys.argv[1:]
root = Path(directory)
module = root / "export.clr"
module.write_text('@pile(1 Mo) @sans_copie @sans_allocation\nexterne "C" fonc double_c(x: e64) : e64 { x + x }\n',
                  encoding="utf-8")
cases = [
    (Path("tests/e2e/sans_allocation.clr"), ""),
    (Path("tests/e2e/enveloppes_explicites.clr"), ""),
    (module, ""),
    (Path("tests/e2e/contrats_cout.clr"), ""),
    (Path("tests/compile_fail/sans_copie_transitive_E0308.clr"), "a -> b -> cloner()"),
    (Path("tests/compile_fail/sans_copie_tableau_E0308.clr"), "dupliquer -> __clair_memcpy"),
    (Path("tests/compile_fail/pile_transitive_E0309.clr"), "petit -> grand_tableau"),
    (Path("tests/compile_fail/pile_cycle_E0309.clr"), "a -> b -> récursion vers a"),
    (Path("tests/compile_fail/pile_indirect_E0309.clr"), "appel indirect"),
    (Path("tests/compile_fail/sans_allocation_transitive_E0307.clr"),
     "calcul -> relais -> feuille -> __clair_alloc"),
    (Path("tests/compile_fail/sans_allocation_cristal_E0307.clr"),
     "capturer -> __clair_chaine_geler -> __clair_alloc"),
    (Path("tests/compile_fail/sans_allocation_indirect_E0307.clr"), "appel indirect"),
    (Path("tests/compile_fail/sans_allocation_ffi_E0307.clr"), "appel externe"),
]
for system in ("macos", "linux", "windows", "android", "freebsd", "netbsd", "openbsd", "dragonfly"):
    arches = ("x86_64",) if system in ("netbsd", "openbsd", "dragonfly") else ("x86_64", "aarch64")
    for arch in arches:
        target = arch + "-" + system
        # Deux appels successifs partagent la pile. Sur Win64, la sonde de
        # la feuille ajoute 24 octets (adresse de retour et deux registres).
        size = 152 if target == "x86_64-windows" else 128
        limits = []
        for budget in (size, size-1):
            sample = root / f"pile_{budget}_E0309.clr"
            sample.write_text(f"@pile({budget} oct)\nfonc deux() {{ vide()\n vide() }}\n"
                              "fonc vide() {}\nfonc principal() : e64 { 0 }\n", encoding="utf-8")
            limits.append((sample, "" if budget == size else f"borne de {size} oct"))
        for src, expected in cases + limits:
            for mode in ("compiler", "vérifier"):
                out = root / (target + "-" + src.stem)
                cmd = [compiler, mode, src, "--cible", target]
                if mode == "compiler":
                    cmd.extend(["-o", out])
                    if src == module:
                        cmd.append({"macos": "--dylib", "windows": "--dll"}.get(system, "--so"))
                result = subprocess.run(cmd, capture_output=True, text=True)
                assert result.returncode == int(bool(expected)), (cmd, result.stderr)
                if expected:
                    assert src.stem[-5:] in result.stderr and expected in result.stderr, (cmd, result.stderr)
                    assert not out.exists(), cmd
