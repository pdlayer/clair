# Processus, signaux et PTY

Modules explicites : `std/posix/processus.clr`, `std/posix/signaux.clr`,
`std/posix/pty.clr`. Ne pas les importer dans un programme multiplateforme sans
sélection de cible : pour le moment seul Linux x86_64 / aarch64 a un backend.
Le test d'intégration nécessite glibc, devpts et Linux ≥ 4.13. L'API ne demande
pas de privilège. Les appels au noyau et les enveloppes de la libc renvoient
**-errno** en cas d'échec, jamais un booléen ni un errno global à lire plus tard.

## Lancer un exécutable

```clair
importer "std/posix/processus.clr"

fonc principal() : e64 {
    fixe args: Liste[Chaîne] = ["printf", "%s", "a b; *"]
    fixe env: Liste[Chaîne] = ["LANG=C"]
    var image = posix_préparer_image(args, env) attraper _ { panique("image invalide") }
    fixe chemin = posix_préparer_chemin("/usr/bin/printf") attraper _ { panique("chemin invalide") }
    fixe pid = posix_fourcher()
    si pid < 0 { rendre 1 }
    si pid == 0 {
        fixe _ = posix_exécuter_image(chemin, mut image)
        posix_sortir_enfant(127)
    }
    var statut: e32 = 0
    var rc = posix_attendre(pid, mut statut, 0)
    tant rc == -4 { rc = posix_attendre(pid, mut statut, 0) }
    si rc != pid { rendre 1 }
    fixe code = posix_code_sortie(statut)
    si code < 0 { rendre (128 + posix_signal_fin(statut)) comme e64 }
    code comme e64
}
```

Les arguments ne passent ni par un shell ni par PATH. Préparer une liste vide
pour un environnement vide, ou fournir explicitement les entrées autorisées.
Les NUL internes, un argv[0] absent/vide, un nom d'environnement vide, sans
séparateur ou dupliqué sont refusés. Les valeurs vides et les caractères
`=` dans une valeur sont admis. La construction d'une liste d'autorisation
et le choix des valeurs restent à l'appelant.

Préparer le chemin et l'image **avant fork** ; ne pas modifier leurs champs.
La table des pointeurs est préallouée et les adresses sont recalculées en
mémoire à chaque exec. Utiliser une image dédiée sans alias mutable.
La suite teste les scénarios de fork en programme mono-thread, pas
l'async-signal-safety du runtime Clair dans un processus multi-thread.

`posix_exécuter_fd` utilise exclusivement execveat avec AT_EMPTY_PATH ; le
descripteur est celui de l'exécutable déjà ouvert et contrôlé par l'appelant.
Pas de repli par /proc ou par chemin en cas d'ENOSYS. Pour un script avec
shebang et un fd CLOEXEC, le noyau peut renvoyer ENOENT ; le module n'essaie
pas de « corriger » ce résultat en divulguant le fd à l'interpréteur.
Un exec réussi ne revient pas ; après échec, nettoyer/abandonner avec
`posix_sortir_enfant` (_exit). L'exemple utilise le code 127 ; pour distinguer
un échec d'exec d'une sortie 127 du programme, utiliser un tube d'erreur CLOEXEC.

## Entrées-sorties et terminal

- `posix_tube(mut paire)` : lecture dans `premier`, écriture dans `second`.
  Les deux fd sont CLOEXEC dès la création. Fermer chaque extrémité inutilisée.
- `posix_dupliquer` suit dup2 : l'appel **ne désactive pas CLOEXEC quand les deux
  numéros sont identiques**. Ne pas supposer que les nouveaux fd sont ≥ 3 si
  les fd standard ont été fermés. Dans ce cas, normaliser les fd avant duplication.
- `posix_sonder(mut fds, délai_ms)` remplit `reçus` sur chaque SondagePosix.
  Vérifier POLLIN/POLLOUT, HUP, ERR et NVAL. Le délai est en millisecondes,
  -1 signifie sans limite. Un EINTR est rendu à l'appelant (recalculer l'échéance).
- `posix_ouvrir_pty(mut paire)` ouvre maître et esclave en CLOEXEC et NOCTTY
  avec TIOCGPTPEER, sans rouvrir le nom du terminal. En cas d'échec, le
  maître est fermé et la paire de sortie ne change pas. Dans l'enfant :
  fermer le maître, créer une session, attacher l'esclave avec
  `posix_terminal_de_contrôle`, dupliquer vers stdin/stdout/stderr puis
  fermer le fd d'origine si distinct. Le parent ferme l'esclave.
  `posix_dimensionner_pty` propage la taille (lignes, colonnes).

## Signaux

Bloquer les signaux voulus avec `posix_masque_signaux(POSIX_BLOQUER, ...)`,
conserver le masque précédent et créer `posix_fd_signaux`. Ce fd non
bloquant/CLOEXEC s'intègre à poll ; `posix_lire_signal` renvoie le numéro,
ou -EAGAIN si la file est vide. Bloquer les signaux dans tous les threads
concernés. Ne pas employer cette API pour les signaux synchrones de faute ni
pour les signaux réservés à la libc. Restaurer le masque dans l'enfant avant
exec et dans le parent à la fin. `posix_signaler` suit kill (pid < -1 : groupe).
`posix_groupe` suit setpgid ; il n'établit pas, à lui seul, un terminal de contrôle.

## Vérification

Depuis la racine : `CLAIR=/chemin/vers/clair tests/posix/processus_linux.sh`.
Le programme compilé avec vérification mémoire teste deux véritables enfants
ELF, argv et envp via un oracle C, exec par fd, redirection, signal, PTY,
dimensions, session et codes d'erreur. Test natif exécuté sur Linux x86_64 ;
aarch64-linux compilé, non exécuté. Ces primitives ne constituent pas une
politique d'authentification, une boucle interactive complète ou une preuve
de sûreté d'un exécutable privilégié.
