#!/bin/sh
# Usage depuis n'importe quel répertoire : CLAIR=/chemin/clair tests/posix/run.sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
compiler=${CLAIR:-"$root/clair"}
case $compiler in /*) ;; *) compiler="$(pwd)/$compiler";; esac
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cd "$root"
for cible in comptes descripteurs transfert; do
    "$compiler" compiler "tests/posix/$cible.clr" --std std -o "$dir/$cible"
done
cd "$dir"
umask 077
ln -s fichier lien
./descripteurs
./transfert
./comptes

# Inspecte également les liens (dont un lien pendant) et un tube sans l'ouvrir.
CLAIR="$compiler" "$root/tests/posix/metadonnees.sh"
