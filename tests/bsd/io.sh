#!/bin/sh
# Run the portable descriptor fixture on a supported POSIX host.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=${CLAIR:-$root/build/s3/clair}
case "$compiler" in /*) ;; *) compiler="$PWD/$compiler";; esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$compiler" compiler "$root/tests/bsd/processus_io.clr" --std "$root/std" --vérifier-mémoire -o "$tmp/io"
"$tmp/io" > "$tmp/out"
cmp "$root/tests/bsd/processus_io.stdout" "$tmp/out"
