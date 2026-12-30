#!/bin/sh
# Native DragonFly LP64 fixture. Requires a C compiler + UFS or another
# filesystem preserving nanosecond timestamps (TMPDIR can select it).
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=$(realpath "${CLAIR:-$root/build/s3/clair}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
cc -std=gnu11 -Wall -Wextra -Werror "$root/tests/dragonfly_posix/stat_abi.c" -o fixture
./fixture
"$compiler" compiler "$root/tests/bsd/freebsd_metadonnees.clr" --cible x86_64-dragonfly --std "$root/std" --vérifier-mémoire -o test
./test

# Ordinary account/group lookup of the runner, without permissions changes.
cc -std=gnu11 -Wall -Wextra -Werror "$root/tests/bsd/freebsd_comptes_abi.c" -o comptes_abi
./comptes_abi > attendu
"$compiler" compiler "$root/tests/bsd/freebsd_comptes.clr" --cible x86_64-dragonfly --std "$root/std" --vérifier-mémoire -o comptes
./comptes > sortie
cmp attendu sortie
