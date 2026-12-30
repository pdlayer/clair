# Métadonnées FreeBSD

Importer `std/posix/metadonnees.clr` sur FreeBSD LP64 x86_64/aarch64.
L'implémentation emploie l'ABI INO64 (FreeBSD 12+, vérifiée sur les
en-têtes officiels de FreeBSD 14.3). Elle n'ouvre pas le fichier et expose le
même contrat que le backend Linux, y compris l'inspection des liens pendants.

## ABI

- [stat.h (14.3)](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/sys/stat.h)
  indique la disposition des champs et les masques de types Unix.
- [_types.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/sys/_types.h),
  [_timespec.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/sys/_timespec.h),
  [x86/_types.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/x86/include/_types.h)
  et [arm64/_types.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/arm64/include/_types.h)
  déterminent les tailles LP64 : mode sur 16 bits, off_t et time_t sur
  64 bits, timespec constitué de deux mots de 64 bits.
- [fcntl.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/sys/fcntl.h)
  fixe AT_FDCWD à -100 et AT_SYMLINK_NOFOLLOW à 0x200.
- [errno.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/sys/sys/errno.h)
  fournit les valeurs BSD, distinctes de celles de Linux pour ELOOP et
  EOPNOTSUPP.
- [libc/sys/Symbol.map](https://github.com/freebsd/freebsd-src/blob/releng/14.3/lib/libc/sys/Symbol.map)
  attribue fstatat à FBSD_1.5. Le code résout explicitement cette version
  via [dlvsym](https://github.com/freebsd/freebsd-src/blob/releng/14.3/include/dlfcn.h),
  évitant les anciennes versions de symboles dont la disposition stat est
  incompatible. Voir [la recherche de symboles par rtld](https://github.com/freebsd/freebsd-src/blob/releng/14.3/libexec/rtld-elf/rtld.c)
  pour le traitement des relocations non versionnées.

Le mode est à +24, les secondes/nanosecondes de modification à +64/+72 et
la taille à +112. Tampon de 256 octets aligné sur 8 ; struct stat fait
224 octets. `tests/bsd/freebsd_stat_abi.c` contient des assertions de
compilation sur l'ABI native et produit les données du test Clair ; exécuter
`tests/bsd/freebsd_metadonnees.sh` sur FreeBSD. Aucun test natif FreeBSD
n'a été exécuté pendant la réalisation initiale ; compilation croisée
effectuée pour les deux architectures.

# Comptes et groupes (consultation seulement)

Importer `std/posix/comptes.clr`. Les opérations de consultation suivantes
sont disponibles : `posix_uid/euid/gid/egid`, `posix_compte_nom/uid`,
`posix_groupe_nom/gid`, les constructeurs vides et `posix_errno`.
Comme sous Linux, la sortie n'est affectée qu'en cas de succès ; les modules NSS
sont appelés par les fonctions réentrantes libc, avec un tampon croissant
plafonné à 1 Mio. Les erreurs sont des codes errno négatifs, ou -ENOENT si
aucune entrée n'est trouvée. Seuls les champs publics nom, UID, GID,
domicile et shell sont copiés ; aucun champ de mot de passe n'est renvoyé.
Les opérations de modification de l'identité, d'appartenance aux groupes et
d'administration de compte ne sont pas implémentées.

En-têtes FreeBSD 14.3 :
[pwd.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/include/pwd.h)
et [grp.h](https://github.com/freebsd/freebsd-src/blob/releng/14.3/include/grp.h).
En LP64, `struct passwd` fait 80 octets ; UID/GID à +16/+20, répertoire
à +48, shell à +56. `struct group` fait 32 octets avec GID à +16.
[libc/gen/Symbol.map](https://github.com/freebsd/freebsd-src/blob/releng/14.3/lib/libc/gen/Symbol.map)
liste les quatre fonctions réentrantes. Le test natif compile des assertions
C sur les en-têtes installés et compare les valeurs Clair à celles de libc
pour le compte ordinaire de l'utilisateur exécutant les tests.
