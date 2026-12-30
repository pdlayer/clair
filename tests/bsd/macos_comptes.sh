#!/bin/sh
# Native Darwin LP64 SDK + ordinary lookup comparison.
# _POSIX_C_SOURCE selects actual-process getgroups, not Darwin default-user variant.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=${CLAIR:-$root/build/s3/clair}
case "$compiler" in /*) ;; *) compiler="$PWD/$compiler";; esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
xcrun cc -std=c11 -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Werror "$root/tests/bsd/macos_comptes_abi.c" -o oracle
./oracle > attendu
"$compiler" compiler "$root/tests/bsd/macos_comptes.clr" --std "$root/std" --vérifier-mémoire -o test
./test > sortie
cmp attendu sortie
