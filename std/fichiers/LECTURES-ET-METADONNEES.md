# Lire sans charger un fichier arbitrairement grand

Importer `std/fichiers/lecture_bornee.clr`. Les deux opérations travaillent
sur les octets bruts (même NUL ou UTF-8 incomplet) et renvoient une `Chaîne`.

- `lire_fichier_limité(chemin, limite)` : tout le fichier ou
  `ErreurLectureBornée.LimiteDépassée`. Un fichier de la taille exacte est
  accepté. Aucune donnée partielle n'est renvoyée en cas d'erreur.
- `lire_préfixe_fichier(chemin, limite)` : jusqu'à cette limite, même si le
  fichier est plus long. Un fichier court renvoie tous ses octets ; une limite
  nulle renvoie la chaîne vide si l'ouverture et la fermeture réussissent.

Une seule ouverture, aucune recherche de position ni sonde de taille : les flux
sans taille connue fonctionnent aussi. La sortie a au plus `limite` octets,
en plus du tampon de lecture fixe (4 Kio) et des capacités de la chaîne et de
stdio. Le mode intégral sonde au plus un octet de plus. Une lecture peut
bloquer sur un flux vivant ; la limite ne constitue pas un délai. Utiliser un
plafond adapté à la mémoire disponible. Les autres erreurs sont
`CheminInvalide` (vide ou NUL), `Ouverture`, `Lecture` et `Fermeture`.

# Inspecter les métadonnées sans ouvrir le fichier

Importer explicitement `std/posix/metadonnees.clr`. Cibles : Linux LP64
(statx, noyau 4.11+), FreeBSD 12+ LP64, NetBSD amd64, OpenBSD amd64,
macOS x86_64/aarch64 (ABI INODE64). Aucun backend Windows ou Android.
Les tests natifs BSD hors macOS restent à exécuter sur leurs systèmes.

- `métadonnées_fichier(chemin)` suit le lien final.
- `métadonnées_sans_suivre(chemin)` décrit le lien final, y compris un lien
  qui pointe vers un fichier absent. Les composants parents sont toujours
  résolus ; un slash final impose la résolution en tant que dossier.

Le résultat `MétadonnéesFichier` expose `genre`, `taille` (octets),
`permissions` (12 bits Unix), `modification_secondes` (secondes Unix, signées)
et `modification_nanosecondes` (fraction de la seconde). Le genre distingue les
fichiers réguliers, dossiers, liens, tubes, sockets, périphériques caractère
et bloc ; les autres types restent `Autre`. La taille est celle annoncée par
le système de fichiers, pas un nombre garanti d'octets lisibles.

Un seul appel système réussi (statx sous Linux, stat/lstat ou fstatat
selon le backend BSD/Darwin). Sous Linux les champs obligatoires sont vérifiés
dans le masque retourné. Les erreurs distinguent notamment les chemins absents,
les composants non dossiers, les boucles de liens, le refus d'accès et
les champs ou noyaux non pris en charge. Le résultat décrit le chemin
au moment de l'appel ; il ne garantit pas l'identité d'une ouverture ultérieure.
