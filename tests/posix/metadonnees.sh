#!/bin/sh
# Linux avec statx ; la préparation impose un mtime connu (GNU touch).
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=$(realpath "${CLAIR:-$root/build/s3/clair}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
printf 'a\000z' > fichier
chmod 640 fichier
touch -m -d @984123.105929606 fichier
ln -s fichier lien
ln -s absent cassé
ln -s boucle boucle
mkfifo tube
"$compiler" compiler "$root/tests/posix/metadonnees.clr" --std "$root/std" --vérifier-mémoire -o test
./test
