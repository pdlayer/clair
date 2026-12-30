#!/usr/bin/env python3
"""Vérifie les arguments reçus par syslog(3) sur l'hôte, sans démon."""
import argparse
import os
from pathlib import Path
import platform
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def verifier_syslog(compiler, tmp):
    system = platform.system()
    if system not in ("Linux", "FreeBSD", "NetBSD", "OpenBSD", "Darwin"):
        raise RuntimeError("Système non pris en charge : " + system)
    exe = tmp / "syslog"
    subprocess.run([compiler, "compiler", HERE / "syslog.clr", "--std",
                    ROOT / "std", "--vérifier-mémoire", "-o", exe], check=True)
    if system == "Darwin":
        mock = tmp / "syslog_mock.dylib"
        options = ["-dynamiclib"]
        insertion = "DYLD_INSERT_LIBRARIES"
    else:
        mock = tmp / "syslog_mock.so"
        options = ["-shared"]
        insertion = "LD_PRELOAD"
    subprocess.run(["cc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-fPIC",
                    *options, HERE / "syslog_mock.c", "-o", mock], check=True)
    r = subprocess.run([exe], env={**os.environ, insertion: str(mock)},
                       capture_output=True, check=True)
    assert r.stdout == (HERE / "syslog.stdout").read_bytes() and r.stderr == b""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("clair", type=Path)
    compiler = parser.parse_args().clair.resolve()
    with tempfile.TemporaryDirectory() as tmp:
        verifier_syslog(compiler, Path(tmp))


if __name__ == "__main__":
    main()
