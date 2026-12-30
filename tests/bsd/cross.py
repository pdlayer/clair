#!/usr/bin/env python3
"""Compiler les fixtures POSIX de chaque cible, sans prétendre les exécuter."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
compiler = Path(sys.argv[1]).resolve()
common = ["tests/bsd/processus_io.clr", "tests/std/journal/syslog.clr", "tests/bsd/imports_posix.clr"]
fixtures = {
    "dragonfly": ["tests/bsd/freebsd_metadonnees.clr", "tests/bsd/freebsd_comptes.clr",
                  "tests/dragonfly_std/systeme.clr", *common],
    "linux": ["tests/posix/metadonnees.clr", *common],
    "freebsd": ["tests/bsd/freebsd_metadonnees.clr", "tests/bsd/freebsd_comptes.clr", *common],
    "netbsd": ["tests/posix/metadonnees.clr", "tests/bsd/netbsd_comptes.clr", *common],
    "openbsd": ["tests/bsd/openbsd_metadonnees.clr", "tests/bsd/openbsd_comptes.clr", *common],
    "macos": ["tests/bsd/macos_metadonnees.clr", "tests/bsd/macos_comptes.clr", *common],
}
with tempfile.TemporaryDirectory() as tmp:
    n = 0
    for system, sources in fixtures.items():
        arches = ["x86_64"] if system in ("netbsd", "openbsd", "dragonfly") else ["x86_64", "aarch64"]
        for arch in arches:
            target = f"{arch}-{system}"
            for src in sources:
                output = Path(tmp) / f"{target}-{Path(src).stem}"
                subprocess.run([compiler, "compiler", root / src, "--std", root / "std",
                                "--cible", target, "--vérifier-mémoire", "-o", output],
                               check=True, stdout=subprocess.DEVNULL)
                assert output.is_file() and output.stat().st_size > 0
                n += 1
            print(f"{target}: {len(sources)} compilations", flush=True)
    print(f"POSIX/BSD : {n} compilations croisées réussies (exécution non vérifiée).")
