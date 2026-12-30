# NetBSD amd64

Imports : `std/posix/metadonnees.clr` et `std/posix/comptes.clr`.
Ce backend cible l'ABI LP64 amd64 de NetBSD (vérifiée dans la branche
`netbsd-10`). Il ne prétend pas prendre en charge d'autres architectures.

- `métadonnées_fichier`, `métadonnées_sans_suivre` : même contrat que le
  backend Linux, à partir de `__stat50` et `__lstat50`. Taille en octets,
  mode Unix sur 12 bits, genre, mtime signé et fraction en nanosecondes.
  Un chemin vide ou contenant un NUL est une erreur. Le noyau applique
  ses règles de résolution du dernier lien et du slash final.
- `posix_uid/euid/gid/egid`, `posix_errno`, `posix_compte_vide`,
  `posix_groupe_vide`, `posix_compte_nom/uid`,
  `posix_groupe_nom/gid`, `posix_groupes`, `posix_groupes_compte` :
  consultation des comptes et groupes **en lecture seule**. Les recherches
  réentrantes copient les chaînes publiques utiles, ne renvoient aucun
  champ de mot de passe et respectent la convention 0 ou -errno NetBSD.
  Les appels Linux de modification des identités/groupes ne sont pas
  fournis sur ce backend.
- Ne pas traiter un résultat de stat comme une garantie sur un futur open.

## ABI et références

- [sys/stat.h](https://github.com/NetBSD/src/blob/netbsd-10/sys/sys/stat.h),
  [sys/types.h](https://github.com/NetBSD/src/blob/netbsd-10/sys/sys/types.h),
  [sys/ansi.h](https://github.com/NetBSD/src/blob/netbsd-10/sys/sys/ansi.h),
  [sys/timespec.h](https://github.com/NetBSD/src/blob/netbsd-10/sys/sys/timespec.h),
  [sys/common_ansi.h](https://github.com/NetBSD/src/blob/netbsd-10/sys/sys/common_ansi.h).
  Disposition amd64 : 152 octets alignés sur 8, mode +8, mtime +64/+72,
  taille +112 ; symboles avec suffixe 50 pour les temps 64 bits.
- [sys/errno.h](https://github.com/NetBSD/src/blob/netbsd-10/sys/sys/errno.h),
  [errno.h](https://github.com/NetBSD/src/blob/netbsd-10/include/errno.h).
  La variable de fil libc s'obtient avec `__errno`.
- [pwd.h](https://github.com/NetBSD/src/blob/netbsd-10/include/pwd.h),
  [getpwnam(3)](https://man.netbsd.org/NetBSD-10.1/getpwnam.3) :
  `__getpwnam_r50`, `__getpwuid_r50`, 72 octets par structure passwd.
- [grp.h](https://github.com/NetBSD/src/blob/netbsd-10/include/grp.h),
  [getgrnam(3)](https://man.netbsd.org/NetBSD-10.1/getgrnam.3) :
  `getgrnam_r`, `getgrgid_r`, 32 octets par structure group.
- [unistd.h](https://github.com/NetBSD/src/blob/netbsd-10/include/unistd.h),
  [getgrouplist.c](https://github.com/NetBSD/src/blob/netbsd-10/lib/libc/gen/getgrouplist.c)
  pour les signatures et le redimensionnement du tableau de groupes.

## Tests

Les fixtures Clair ont été compilées pour `x86_64-netbsd` avec
`--vérifier-mémoire` depuis Linux ; les noms des symboles libc ont été
contrôlés dans les ELF. L'exécution sur NetBSD n'a pas été vérifiée ici.

Sur une machine NetBSD amd64, depuis la racine du dépôt et avec un compte
ordinaire existant : `CLAIR=/chemin/vers/clair sh tests/bsd/netbsd_run.sh`.
Le script vérifie l'ABI avec les en-têtes C du système, impose une date
de modification précise sur un fichier temporaire (nécessite un système
de fichiers prenant en charge les nanosecondes), teste les erreurs de
chemin, les liens et une consultation des comptes/groupes sans modification.
