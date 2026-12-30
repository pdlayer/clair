#!/bin/sh
# CLAIR=/path/to/clair tests/bsd/openbsd.sh (on OpenBSD amd64 only).
set -eu
[ "$(uname -s)" = OpenBSD ] && [ "$(uname -m)" = amd64 ] || {
    echo "Test requis sur OpenBSD amd64." >&2
    exit 1
}
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=${CLAIR:-"$root/build/s3/clair"}
case $compiler in /*) ;; *) compiler="$(pwd)/$compiler";; esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
${CC:-cc} -Wall -Wextra -Werror -std=gnu11 "$root/tests/bsd/openbsd_abi.c" -o abi
./abi > attendu
for test in metadonnees comptes; do
    "$compiler" compiler "$root/tests/bsd/openbsd_$test.clr" --std "$root/std" --cible x86_64-openbsd --vérifier-mémoire -o "$test"
done
./metadonnees
./comptes > réel
diff -u attendu réel
