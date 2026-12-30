#!/usr/bin/env python3
"""Linux: stderr, échec d'écriture, rappel en mode brut et ABI syslog sans démon."""
import argparse
import fcntl
import os
from pathlib import Path
import pty
import select
import struct
import subprocess
import tempfile
import termios

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("clair", type=Path)
    compiler = parser.parse_args().clair.resolve()
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)

        def build(name):
            exe = tmp / name
            subprocess.run([compiler, "compiler", HERE / (name + ".clr"), "--std",
                            ROOT / "std", "--vérifier-mémoire", "-o", exe], check=True)
            return exe

        exe = build("diagnostic")
        r = subprocess.run([exe], capture_output=True, check=True)
        assert r.stdout == b"" and r.stderr == b'ERROR "rien sur stdout"\n'
        with open("/dev/full", "wb") as full:
            r = subprocess.run([exe], stdout=subprocess.PIPE, stderr=full)
        assert r.stdout == b"" and r.returncode == 17

        exe = build("terminal")
        master, slave = pty.openpty()
        try:
            fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 37, 83, 0, 0))
            orig = termios.tcgetattr(slave)
            child = subprocess.Popen([exe], stdin=subprocess.PIPE, stdout=slave,
                                     stderr=subprocess.PIPE)
            try:
                assert select.select([child.stderr], [], [], 5)[0]
                assert child.stderr.readline() == b"R\n"
                assert not termios.tcgetattr(slave)[3] & (termios.ECHO | termios.ICANON)
                _, remainder = child.communicate(b"x", timeout=5)
                assert child.returncode == 0 and remainder == b""
                assert termios.tcgetattr(slave) == orig
            finally:
                child.kill()
                child.wait()
        finally:
            os.close(slave)
            os.close(master)

        exe = build("syslog")
        mock = tmp / "syslog_mock.so"
        subprocess.run(["cc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-shared",
                        "-fPIC", HERE / "syslog_mock.c", "-o", mock], check=True)
        r = subprocess.run([exe], env={**os.environ, "LD_PRELOAD": str(mock)},
                           capture_output=True, check=True)
        assert r.stdout == (HERE / "syslog.stdout").read_bytes() and r.stderr == b""


if __name__ == "__main__":
    main()
