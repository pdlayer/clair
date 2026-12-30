#!/bin/sh
# Verify native Darwin ABI and actual filesystem behavior on Intel/Apple Silicon.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=${CLAIR:-$root/build/s3/clair}
case "$compiler" in /*) ;; *) compiler="$PWD/$compiler";; esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
printf 'a\000z' > fichier
chmod 640 fichier
ln -s fichier lien
ln -s absent cassé
ln -s boucle boucle
ln -s . dossier
mkfifo tube
xcrun cc -std=c11 -D_DARWIN_C_SOURCE -Wall -Wextra -Werror "$root/tests/bsd/macos_metadonnees_abi.c" -o setup
./setup
"$compiler" compiler "$root/tests/bsd/macos_metadonnees.clr" --std "$root/std" --vérifier-mémoire -o test
./test
