# Descripteurs POSIX portables

`importer "std/posix/io.clr"`

Ce module bas niveau propose les opérations courantes sur les descripteurs sur
Linux, macOS, FreeBSD, NetBSD et OpenBSD. Il ne remplace pas le module
`std/posix/descripteurs.clr` spécifique à Linux : pas de syscall Linux,
d'ouverture de chemins, de statx ni de gestion des identifiants.

- `créer_tube_io(mut tube)` initialise un `TubeIO { lecture, écriture }`.
  Un tube est bloquant et ses descripteurs sont héritables (pas CLOEXEC).
  L'appelant doit fermer les deux extrémités quand il n'en a plus besoin et
  avant de lancer un programme indépendant. Ne pas supposer de protection
  contre une création de processus concurrente.
- `lire_io(fd, mut tampon, début, nombre)` lit dans une tranche de
  `Liste[n8]`. `écrire_io(fd, données, début, nombre)` écrit depuis une tranche.
  Elles ne changent pas la longueur de la liste ; la plage est vérifiée avant
  tout accès. Une demande vide valide ne touche pas le descripteur.
- `écrire_tout_io(fd, données)` répète les écritures partielles et conserve le
  nombre d'octets transmis dans `TransfertIO { octets, code }`. Les lectures
  et écritures reprennent EINTR, mais laissent EAGAIN à l'appelant. Le
  comportement normal de SIGPIPE de write(2) est conservé.
- `sonder_io(mut fds, délai)` sonde une liste de
  `SondageIO { fd, événements, reçus }`. Le délai est en millisecondes
  (`-1` pour attendre indéfiniment), et les constantes `IO_LISIBLE`,
  `IO_INSCRIPTIBLE`, `IO_PRIORITAIRE`, `IO_ERREUR`, `IO_RACCROCHÉ`,
  `IO_INVALIDE` sont des masques. Après un succès, lire les masques `reçus`
  de chaque entrée ; une entrée peut signaler plusieurs événements.
  L'appelant décide comment gérer une interruption (EINTR).
- `fermer_io(fd)` effectue un seul appel à close(2), sans relance
  automatique après une interruption.

Les résultats négatifs correspondent aux valeurs **natives** de `-errno`
(par exemple EAGAIN n'a pas partout la même valeur numérique).

## ABI

Les déclarations de poll(2) et l'accès à errno sont séparés par cible :
`nfds_t` est un entier non signé de 32 bits sur les BSD et macOS, mais de
64 bits sur les cibles Linux LP64. Les champs de pollfd sont un int suivi
de deux short. Références primaires pour les constantes et signatures :

- FreeBSD : [poll.h](https://github.com/freebsd/freebsd-src/blob/main/sys/sys/poll.h), [errno.h](https://github.com/freebsd/freebsd-src/blob/main/sys/sys/errno.h)
- NetBSD : [poll.h](https://github.com/NetBSD/src/blob/trunk/sys/sys/poll.h), [errno.h](https://github.com/NetBSD/src/blob/trunk/include/errno.h)
- OpenBSD : [poll.h](https://github.com/openbsd/src/blob/master/sys/sys/poll.h), [errno.h](https://github.com/openbsd/src/blob/master/include/errno.h), [pipe(2)](https://man.openbsd.org/pipe.2), [read(2)](https://man.openbsd.org/read.2), [write(2)](https://man.openbsd.org/write.2), [close(2)](https://man.openbsd.org/close.2)
- macOS : [poll.h](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/sys/poll.h), [errno.h](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/sys/errno.h)

Le test `tests/bsd/processus_io.clr` couvre un tube réel, les octets nuls,
les erreurs de plage et de fd, les délais de sondage, les descripteurs
ignorés/invalides et EOF. Vérification native Linux x86_64 avec
`--vérifier-mémoire` ; compilation croisée pour les cibles Linux, BSD et
macOS prises en charge (pas de validation d'exécution BSD/macOS ici).
