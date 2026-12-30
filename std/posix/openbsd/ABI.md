# OpenBSD amd64 : métadonnées et consultations de comptes

Ce backend utilise les appels publics libc, sans appel système direct ni
modification des identités/groupes du processus. Les erreurs de comptes
restent exprimées par `0` (succès) ou `-errno` (échec), avec les codes
OpenBSD, non ceux de Linux. Les fonctions de recherche ne publient pas les
champs de mot de passe et ne consultent pas les variantes `*_shadow`.

## Sources et layout

Les offsets ci-dessous sont dérivés des types LP64 et alignements d'OpenBSD
amd64. Le test C natif `tests/bsd/openbsd_abi.c` les contrôle contre les
en-têtes du système :

- [sys/sys/stat.h (1.29)](https://github.com/openbsd/src/blob/master/sys/sys/stat.h)
  décrit `struct stat`, taille 128, alignement 8, mode à 0, mtime à 48
  (fraction à 56), taille à 80 ;
- [sys/sys/_types.h (1.10)](https://github.com/openbsd/src/blob/master/sys/sys/_types.h),
  [sys/arch/amd64/include/_types.h (1.19)](https://github.com/openbsd/src/blob/master/sys/arch/amd64/include/_types.h)
  et [sys/sys/time.h](https://github.com/openbsd/src/blob/master/sys/sys/time.h)
  établissent les tailles des types entiers, de `time_t` et de `timespec` ;
- [include/errno.h (1.3)](https://github.com/openbsd/src/blob/master/include/errno.h)
  et [sys/sys/errno.h](https://github.com/openbsd/src/blob/master/sys/sys/errno.h)
  donnent la fonction d'accès à errno et ses valeurs ;
- [include/pwd.h (1.26)](https://github.com/openbsd/src/blob/master/include/pwd.h)
  donne `struct passwd`, taille 72, alignement 8, uid/gid à 16/20,
  domicile/shell à 48/56 ;
- [include/grp.h (1.13)](https://github.com/openbsd/src/blob/master/include/grp.h)
  donne `struct group`, taille 32, alignement 8, gid à 16.

Les pages de manuel [stat(2)](https://man.openbsd.org/stat.2),
[getpwnam(3)](https://man.openbsd.org/getpwnam.3),
[getgrnam(3)](https://man.openbsd.org/getgrnam.3),
[getgroups(2)](https://man.openbsd.org/getgroups.2) et
[getgrouplist(3)](https://man.openbsd.org/getgrouplist.3)
définissent les conventions d'appel et de retour. La consultation réentrante
de comptes/groupes a une limite de tampon de 1 Mio ; les sorties restent
inchangées si la recherche échoue. La recherche de groupes d'un compte
utilise `getgrouplist` ; il faut la sérialiser avec les autres parcours
`getgrent` et vérifier séparément l'existence du compte.

## Tests natifs

Sur OpenBSD amd64, avec le compilateur construit :
`CLAIR=/chemin/clair tests/bsd/openbsd.sh`.
Le script vérifie le layout C local, crée dans un répertoire temporaire un
fichier avec permissions/date de modification connues, des liens et un
tube nommé, puis vérifie les résultats Clair et les consultations de
comptes/groupes contre libc C. Exécuter en utilisateur normal.
