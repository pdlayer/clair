# Comptes Unix et fichiers par descripteur

Imports explicites : `std/posix/comptes.clr` et `std/posix/descripteurs.clr`.
Implémentation Linux LP64 x86_64/aarch64, libc avec NSS pour les comptes.
Ce document décrit le contrat Linux complet. Les implémentations BSD des
comptes, limitées aux consultations, sont documentées dans leurs dossiers ;
les descripteurs Linux restent spécifiques à Linux. Voir la matrice de
[std/README.md](../README.md). Aucun repli sur une disposition supposée.
Les fonctions de métadonnées utilisent `statx` (noyau 4.11+). Une interdiction
seccomp, un noyau trop ancien ou un champ indisponible est une erreur, pas un
fichier dont les attributs seraient zéro.

## Convention

Les fonctions de recherche et de modification rendent **0 ou -errno**.
Sur erreur, une sortie `mut` de recherche ou de stat reste inchangée.
Les créations de fd et les lectures rendent une quantité positive ou nulle sur
succès, négative sur erreur. Ne pas tester simplement `fd != 0` : 0 est valide.
Les appels système Linux fournissent eux-mêmes leur code d'erreur, sans
consulter la variable libc `errno`. `posix_errno()` est réservé aux appels FFI
libc qui indiquent explicitement un échec.

## Comptes

- `posix_uid/euid/gid/egid()` : identifiants réels/effectifs (`n32`).
- `posix_compte_uid(uid, mut compte)`, `posix_compte_nom(nom, mut compte)` :
  compte, groupe principal, nom, répertoire personnel et shell. Initialiser la
  sortie avec `posix_compte_vide()`. De même, `posix_groupe_gid/nom` et
  `posix_groupe_vide()` pour le nom et le gid d'un groupe. Les chaînes
  appartiennent à Clair ; aucune référence au tampon temporaire NSS. Un nom
  vide ou avec NUL rend -EINVAL ; une entrée inexistante rend -ENOENT. Les
  recherches `*_r` agrandissent le tampon sur ERANGE jusqu'à 1 Mio.
- `posix_groupes(mut liste)` : groupes supplémentaires **du processus**.
  `posix_groupes_compte(nom, gid_principal, mut liste)` interroge les groupes
  **d'un compte nommé**. Vérifier le compte séparément : la présence du gid
  principal dans la liste n'atteste pas l'existence de l'utilisateur.
- `posix_initialiser_groupes(nom, gid)`, `posix_definir_groupes(liste)`,
  `posix_definir_gids(r, e, s)`, `posix_definir_uids(r, e, s)` modifient les
  identifiants du processus via **libc** (et non d'un seul thread par syscall).
  Pour abandonner des privilèges dans un enfant prévu à cet effet : régler les
  groupes supplémentaires, puis les gids, puis les uids. Vérifier **chaque**
  retour, ne jamais continuer après échec. Aucune opération n'est annulée si
  une opération ultérieure échoue.

## Fichiers

`posix_ouvrir_at(dirfd, chemin, flags, mode)` ajoute atomiquement O_CLOEXEC et
O_NOFOLLOW. Les flags acceptés sont les constantes POSIX_LECTURE/ECRITURE/
LECTURE_ECRITURE, CREER, EXCLUSIF, TRONQUER, AJOUT, NON_BLOQUANT (toutes avec
préfixe POSIX_) et `posix_drapeau_dossier()`. Le mode de création est soumis
à l'umask. O_NOFOLLOW protège le dernier composant, **pas** ses parents.
Avec un répertoire déjà ouvert et fiable, utiliser
`posix_ouvrir_enfant(dirfd, nom, flags, mode)` : refuse slash, « . », « .. »
et NUL. Pour l'inspection du fichier effectivement ouvert :

```clair
fixe fd = posix_ouvrir_enfant(dir, "regles", POSIX_LECTURE | POSIX_NON_BLOQUANT, 0)
si fd < 0 { rendre 1 }
var s = PosixStat(mode: 0, uid: 0, gid: 0, liens: 0, inode: 0, taille: 0)
fixe rc = posix_stat_fd(fd, mut s)
si rc != 0 ou (s.mode & 0xf000) != 0x8000 {
    fixe _ = posix_fermer(fd)
    rendre 2
}
((( Vérifier propriétaire, permissions et autres contraintes avant de lire fd. )))
```

- `posix_stat_fd` travaille sur l'objet ouvert ; `posix_lstat_at` décrit le
  lien final sans le suivre, mais ne lie pas une ouverture ultérieure à cet inode.
- `posix_drapeaux_fd` : F_GETFD ; `posix_drapeaux_ouverture` : F_GETFL ;
  `posix_dupliquer_fd` : F_DUPFD_CLOEXEC. `posix_verrouiller` utilise
  `flock` (partagé, exclusif, non bloquant ou déverrouillage).
- `posix_lire(fd, mut buf)` lit dans une liste pré-dimensionnée, réessaie EINTR
  et conserve les lectures courtes ; seuls les premiers octets annoncés sont
  valides. 0 signifie EOF pour une requête non vide.
  `posix_ecrire_tout(fd, donnees)` accepte du binaire (NUL inclus) et rend
  `PosixTransfert(octets, code)`, y compris le progrès partiel en cas d'erreur.
  Aucune boucle active sur EAGAIN. La disposition de SIGPIPE reste celle
  du processus.
- `posix_fermer(fd)` ne réessaie pas close après EINTR sur Linux. Considérer
  le fd comme consommé, même si close signale une erreur.

## Vérification

`CLAIR=/chemin/vers/clair tests/posix/run.sh` compile et exécute les sondes
dans un répertoire temporaire, sans privilèges. Le compte de test doit être
présent dans NSS. Les sondes vérifient comptes/groupes, NUL, absence, mode et
taille, lien symbolique refusé, CLOEXEC, duplication, exclusion par verrou,
lecture binaire, EOF, EBADF et avancement partiel sur un pipe non bloquant.
Les tests d'identifiants ne demandent aucun changement d'utilisateur ou de
groupe. La compilation croisée se fait avec `--cible aarch64-linux` ; elle ne
remplace pas une exécution native.
