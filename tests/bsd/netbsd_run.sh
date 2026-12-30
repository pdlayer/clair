#!/bin/sh
# Native NetBSD amd64, run as an ordinary user on a nanosecond-capable FS.
set -eu
if [ "$(uname -s)" != NetBSD ] || [ "$(uname -m)" != amd64 ]; then
    echo "NetBSD/amd64 requis." >&2
    exit 77
fi
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=$(realpath "${CLAIR:-$root/build/s3/clair}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
printf 'a\000z' > fichier
chmod 640 fichier
ln -s fichier lien
ln -s absent cassé
ln -s boucle boucle
mkfifo tube
"${CC:-cc}" -std=c11 -Wall -Wextra -Werror "$root/tests/bsd/netbsd_abi.c" -o abi
./abi
"$compiler" compiler "$root/tests/posix/metadonnees.clr" --std "$root/std" --vérifier-mémoire -o meta
./meta
"$compiler" compiler "$root/tests/bsd/netbsd_comptes.clr" --std "$root/std" --vérifier-mémoire -o comptes
./comptes
echo "NetBSD : métadonnées et comptes OK."
