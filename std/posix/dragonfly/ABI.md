# DragonFly 6.4 x86_64: POSIX en lecture seule

Les points d’entrée sont `std/posix/{comptes,metadonnees,syslog}.clr`.
Aucun changement d’identité, d'appartenance aux groupes ou de privilèges.
Les recherches réentrantes par nom ou par ID copient les chaînes avant de
libérer le tampon; les groupes supplémentaires ne sont pas énumérés.

Sources de l’ABI, branche DragonFly_RELEASE_6_4 :

- [stat.h](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/sys/sys/stat.h) et [fcntl.h](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/sys/sys/fcntl.h) : `fstatat`, `AT_FDCWD=0xfffafdcd`, `AT_SYMLINK_NOFOLLOW=1`. `struct stat` fait 128 octets en LP64 : mode +16, mtime +48/+56, taille +80. Aucune dépendance aux symboles versionnés de FreeBSD.
- [pwd.h](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/include/pwd.h) et [grp.h](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/include/grp.h) : les structures passwd/group correspondent au modèle BSD LP64 partagé (80/32 octets).
- [errno.h](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/sys/sys/errno.h) et [table des symboles libc](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/libc/gen/Symbol.map) : `__errno_location` est le point d'entrée exporté pour les liaisons externes. `__error` est inline.
- [syslog.h](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/sys/sys/syslog.h) : interface syslog variadique et constantes LOG_USER/ERR/WARNING/INFO/DEBUG.

Sur DragonFly, exécuter `CLAIR=/chemin/clair sh tests/dragonfly_posix/native.sh`
sur un système de fichiers préservant les nanosecondes. Le test vérifie
l'ABI contre les en-têtes natifs, les métadonnées des fichiers/liens/FIFO
et compare les résultats des comptes/groupes du processus avec libc.
