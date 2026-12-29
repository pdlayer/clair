#!/bin/sh
# Tests d'intégration non privilégiés. Linux x86_64 ou aarch64, glibc, devpts monté.
set -eu
R=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=$(realpath "${CLAIR:-$R/clair}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
cc -Wall -Wextra -Werror "$R/tests/posix/processus_enfant.c" -o enfant
"$compiler" compiler "$R/tests/posix/processus_linux.clr" --std "$R/std" -o test --vérifier-mémoire
CLAIR_NE_PAS_HERITER=interdit ./test
