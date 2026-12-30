# Bibliothèque standard de Clair

Les modules sont écrits en Clair et compilés avec le programme. Aucune dépendance à `libm` : `std/calcul/maths.clr` est intégralement en Clair pur. Sur Linux et Android, les appels système de `std/os/linux/*` (`getrandom`, `clock_gettime`, `nanosleep`, `faccessat`, `uname`, `statfs`, `openat`/`getdents64`/`getcwd`/`readlinkat`/`mkdirat`/`unlinkat`, `getpid`, sockets TCP) passent directement par `Sys.appel_système` (`syscall` / `svc #0`). Les autres opérations POSIX utilisent la bibliothèque C du système, et Windows utilise `msvcrt.dll` / `kernel32.dll` / `advapi32.dll` / `ws2_32.dll`.

```clair
importer "std/systeme/environnement.clr"
importer "std/texte/texte.clr"
importer "std/fichiers/fichier.clr"

fonc principal() : e64 {
    afficher(environnement("USER", "?").imprimable())
    fixe texte = lire_fichier("/etc/hosts") attraper _ { rendre 1 }
    pour ligne dans texte.lignes() {
        fixe s = ligne.rogner()
        si non s.est_vide() et non s.commence_par("#") { afficher(s) }
    }
    0
}
```

Le raccourci `importer "std/std.clr"` charge les modules usuels, sans entraîner de dépendance à zlib, Linux-PAM ou libxcrypt. Les interfaces POSIX de bas niveau (dont métadonnées et syslog), les modules d'authentification et le hachage de fichiers restent à importer explicitement. Comme les autres imports Clair, ces déclarations partagent la portée globale. Les noms préfixés par `std_` sont réservés aux détails d'implémentation.

Le préfixe `std/` désigne le dossier `std` voisin du chemin d'invocation de Clair. Pour un binaire déplacé, un lien symbolique ou une commande sans chemin dans le PATH, préciser `--std /chemin/vers/std` avec `compiler` ou `vérifier`. Un import local dans un dossier du même nom s'écrit `importer "./std/local.clr"`.

## Organisation des imports

| Domaine | Modules (`.clr`) |
| --- | --- |
| [`std/texte/`](texte/) | [`texte`](texte/texte.clr), [`octets`](texte/octets.clr), [`motif`](texte/motif.clr), [`encodage`](texte/encodage.clr), [`unicode`](texte/unicode.clr) |
| [`std/fichiers/`](fichiers/) | [`chemin`](fichiers/chemin.clr), [`fichier`](fichiers/fichier.clr), [`dossier`](fichiers/dossier.clr), [`lecture_bornee`](fichiers/lecture_bornee.clr) |
| [`std/systeme/`](systeme/) | [`systeme`](systeme/systeme.clr), [`cli`](systeme/cli.clr), [`environnement`](systeme/environnement.clr), [`identite`](systeme/identite.clr), [`materiel`](systeme/materiel.clr), [`processus`](systeme/processus.clr), [`terminal`](systeme/terminal.clr), [`temps`](systeme/temps.clr), [`date`](systeme/date.clr), [`journal`](systeme/journal.clr) |
| [`std/donnees/`](donnees/) | [`liste`](donnees/liste.clr), [`file`](donnees/file.clr), [`table`](donnees/table.clr), [`csv`](donnees/csv.clr), [`json`](donnees/json.clr), [`toml`](donnees/toml.clr), [`zlib`](donnees/zlib.clr), [`tas`](donnees/tas.clr), [`recherche`](donnees/recherche.clr) |
| [`std/reseau/`](reseau/) | [`reseau`](reseau/reseau.clr), [`http`](reseau/http.clr) |
| [`std/calcul/`](calcul/) | [`maths`](calcul/maths.clr), [`nombres`](calcul/nombres.clr) |
| [`std/securite/`](securite/) | [`crypto`](securite/crypto.clr), [`aleatoire`](securite/aleatoire.clr), [`crypto_fichier`](securite/crypto_fichier.clr) (facultatif) |
| [`std/concurrence/`](concurrence/) | [`atomique`](concurrence/atomique.clr), [`verrou`](concurrence/verrou.clr), [`canal`](concurrence/canal.clr), [`fil`](concurrence/fil.clr) (facultatif via `std/concurrence.clr`) |
| [`std/posix/`](posix/) | [`comptes`](posix/comptes.clr), [`descripteurs`](posix/descripteurs.clr), [`processus`](posix/processus.clr), [`pty`](posix/pty.clr), [`signaux`](posix/signaux.clr), [`metadonnees`](posix/metadonnees.clr), [`syslog`](posix/syslog.clr), [`io`](posix/io.clr) (facultatifs, voir matrice des cibles) |
| [`std/auth/`](auth/) | [`pam_linux`](auth/pam_linux.clr), [`shadow_linux`](auth/shadow_linux.clr), [`xcrypt_linux`](auth/xcrypt_linux.clr), [`bsd_openbsd`](auth/bsd_openbsd.clr) (facultatifs, voir les ABI ci-dessous) |

Les anciens chemins plats restent utilisables : `importer "std/fichier.clr"` importe désormais `std/fichiers/fichier.clr`. On peut mélanger les deux formes, y compris avec `std/std.clr`, sans déclarations en double. Pour un nouveau module, importer directement son chemin de domaine. `std/donnees/zlib.clr` reste facultatif.

## Texte (`std/texte/texte.clr`)

Le module `std/texte/octets.clr` fournit `contient_octet` et est inclus dans `std/texte/texte.clr`. Les opérations portent sur des octets. La notation méthode fonctionne aussi pour les fonctions des autres modules.

| Appel | Résultat |
| --- | --- |
| `s.commence_par(prefixe)`, `s.finit_par(suffixe)` | Test exact, sensible à la casse |
| `s.contient_octet(b)` | Présence d'un octet |
| `s.trouver(motif)`, `s.contient(motif)` | Position (`~n64`) ou présence d'une sous-chaîne |
| `s.rogner()` | Retire les espaces ASCII, tabulations et fins de ligne aux deux extrémités |
| `s.découper(58)` | Liste de chaînes séparées par le caractère deux-points, champs vides conservés |
| `joindre(morceaux, sep)` | Concatène une `Liste[Chaîne]` avec `sep` |
| `s.remplacer(ancien, nouveau)` | Remplace toutes les occurrences non chevauchantes |
| `s.minuscules_ascii()`, `s.majuscules_ascii()` | Conversion de casse ASCII |
| `s.lignes()` | Découpe sur LF ou CRLF, sans ligne supplémentaire après un LF final |
| `s.imprimable()` | Retire les contrôles ASCII 0–31 et 127 |

## Unicode strict (`std/texte/unicode.clr`)

`utf8_valide`, `utf8_première_erreur`, `utf8_suivant` (curseur en octets), `utf8_ajouter`, `utf8_longueur` et `utf8_tranche`. Décodage strict des valeurs scalaires ; les erreurs ne déplacent pas le curseur ni ne modifient la destination. Les opérations par scalaire ne comptent pas les graphèmes et n'effectuent pas de normalisation. Voir [Unicode](../docs/unicode.md).

## Nombres (`std/calcul/nombres.clr`)

| Appel | Résultat |
| --- | --- |
| `s.naturel()` / `n.décimal()` | Entier non signé strict (`~n64`) / texte décimal |
| `s.entier()` / `e.entier_texte()` | Entier signé strict (`~e64`, incl. `-9223372036854775808`) / texte décimal |
| `s.hexadécimal()` / `n.vers_hex()` | Entier hexadécimal strict (`~n64`) / texte hexadécimal minuscule |

## Chemins (`std/fichiers/chemin.clr`)

- `séparateur_chemin()` (`\` sous Windows, `/` sinon), `est_absolu(chemin)`, `joindre_chemin(a, b)`, `dossier_parent(chemin)`, `nom_fichier(chemin)`, `extension(chemin)` (`~Chaîne`).
- Prend en charge les chemins POSIX (`/usr/bin`) et Windows (séparateur `\`, chemins mixtes `/`/`\`, lecteurs `C:\` / `C:/` / `C:rel`, chemins UNC `\\serveur\partage`), en préservant la racine lors des appels à `dossier_parent` et `nom_fichier`.

## Lectures bornées

`std/fichiers/lecture_bornee.clr` fournit `lire_fichier_limité(chemin, limite)` (tout le fichier ou erreur explicite de dépassement) et `lire_préfixe_fichier(chemin, limite)` (au plus la limite en octets). Les données sont binaires, sans seek, et l'ouverture est unique. Le module explicite `std/posix/metadonnees.clr` fournit type, taille, permissions et mtime en lecture seule, avec ou sans suivre le dernier lien symbolique. Voir [lectures et métadonnées](fichiers/LECTURES-ET-METADONNEES.md) pour les contrats et plateformes.

## Système

| Import | Contrat |
| --- | --- |
| `std/systeme/environnement.clr` | `variable(nom)` renvoie un `~Chaîne`. Une variable vide reste présente. `environnement(nom, defaut)` fournit une valeur de repli. |
| `std/systeme/terminal.clr` | `est_terminal(fd)`, `taille_terminal(fd)` (`~TailleTerminal` via `TIOCGWINSZ`), `activer_mode_brut(fd)` / `restaurer_terminal(fd, etat)` (`termios`), `lire_touche(fd)`, `installer_signal(sig, gestionnaire)` (`SIGINT`/`SIGTERM`/`SIGWINCH`), `dormir_ms(ms)` (`nanosleep`), `écrire_stdout(donnees)` (boucle `write`). |
| `std/systeme/journal.clr` | `journal_formater`, `journal_actif`, `journal_écrire` : journal à niveaux, champs échappés et choix stdout/stderr. Voir [journal et terminal](../docs/journal.md). |
| `std/systeme/identite.clr` | `systeme()` fournit les champs `hote`, `noyau` et `machine` de `uname`. |
| `std/systeme/materiel.clr` | `processeur()` (`~Chaîne`), `mémoire_totale()` (`~n64` en octets), `coeurs_cpu()` (`~n64`), `disque(chemin)` (`~Disque` avec `total` et `disponible` en octets via `statvfs`). |
| `std/systeme/temps.clr` | `secondes_unix()` et `depuis_démarrage()` renvoient des secondes entières en `~n64`. `instant_monotone()`, `millisecondes_écoulées`, `échéance_après`, `millisecondes_restantes` : horloge monotone en millisecondes, échéances et calculs vérifiés. |

Le module `std/systeme/systeme.clr` (également `std/systeme.clr`) regroupe le texte, l’environnement, le terminal et l’identité. Les sources sous `interne/` et `os/` sont des détails d’implémentation.

Les modules de temps, matériel, terminal et dossiers sélectionnent leurs sources avec `{os}` selon la cible de compilation (`x86_64-macos`, `x86_64-linux`, `aarch64-linux`, `aarch64-macos`, `aarch64-android`, `aarch64-windows`, `x86_64-freebsd`, `aarch64-freebsd`, `x86_64-android`, `x86_64-netbsd`, `x86_64-openbsd`, `x86_64-dragonfly`, `x86_64-windows`). Sur macOS, ils utilisent `sysctlbyname`, `statvfs`, `opendir`/`readdir` (suffixe `$INODE64` sur Intel) et l’horloge système. Sous Linux et Android, ils interrogent `/proc/cpuinfo`, `/proc/meminfo`, `statvfs`, `opendir`/`readdir` et `CLOCK_BOOTTIME`. Sous FreeBSD, ils utilisent `sysctlbyname` (`hw.model`, `hw.physmem`, `hw.ncpu`), `statvfs`, `opendir`/`readdir` et `CLOCK_UPTIME`. Le backend DragonFly x86-64 est expérimental : voir [les vérifications et leurs limites](../docs/dragonfly.md). Sous NetBSD et OpenBSD, ils utilisent `sysctl` avec `CTL_HW`, `statvfs` et `CLOCK_MONOTONIC`. Sous Windows, ils appellent directement `kernel32.dll`, `advapi32.dll` et la bibliothèque C (`msvcrt.dll` sur x86_64, `ucrtbase.dll` sur ARM64) (`GetSystemInfo`, `GlobalMemoryStatusEx`, `RegGetValueA`, `GetDiskFreeSpaceExA`, `FindFirstFileA`, `GetTickCount64`, console Win32). Si une mesure est indisponible, la fonction renvoie `Aucun`.

## Interfaces POSIX de bas niveau (`std/posix/`)

Ces imports explicites complètent les modules portables de haut niveau.
Les opérations à bas niveau retournent des valeurs non négatives en cas
de succès ou des codes natifs `-errno` en cas d'échec. Les métadonnées
emploient une union d'erreur typée. Aucun repli simulé sur Windows ou Android.

| Import | Linux LP64 | FreeBSD LP64 | NetBSD amd64 | OpenBSD amd64 | Darwin LP64 (macOS) |
| --- | --- | --- | --- | --- | --- |
| `std/posix/metadonnees.clr` | statx 4.11+ | stat ABI INO64 (12+) | stat ABI 50 | stat/lstat | stat INODE64 |
| `std/posix/comptes.clr` | recherches et groupes, API complète | consultations UID/GID et comptes/groupes | consultations et liste des groupes | consultations et liste des groupes | consultations et groupes du processus |
| `std/posix/io.clr` | lecture/écriture, tube, poll, fermeture | idem | idem | idem | idem |
| `std/posix/syslog.clr` | journal système | idem | idem | idem | idem |
| `std/posix/descripteurs.clr`, `processus.clr`, `pty.clr`, `signaux.clr` | spécifique Linux | non disponibles | non disponibles | non disponibles | non disponibles |

Le module `io` ne remplace pas `descripteurs` : ses tubes sont bloquants,
héritables, et les erreurs `-errno` utilisent les numéros natifs, pas
nécessairement ceux de Linux. Voir [I/O POSIX](../docs/posix/io.md),
[lectures et métadonnées](fichiers/LECTURES-ET-METADONNEES.md),
[FreeBSD](posix/freebsd/FREEBSD.md), [NetBSD](posix/netbsd/README.md)
et [OpenBSD](posix/openbsd/ABI.md) pour les contrats ABI et tests. Sous Darwin, le backend utilise les interfaces libc INODE64 et les consultations passwd/group réentrantes. La liste `getgroups` du processus peut être incomplète lorsque les groupes sont gérés dynamiquement ; ne pas en déduire une autorisation. Les noms de cibles `*-macos` restent inchangés.

Vérification Linux native et compilation croisée des cibles BSD/Darwin.
Les scripts dans `tests/bsd/` vérifient les ABI avec les en-têtes natives
et le comportement réel ; l'exécution sur FreeBSD/NetBSD/OpenBSD reste
à effectuer sur leurs systèmes respectifs. Les scripts macOS sont
intégrés à la CI. Le [contrat Linux des comptes et des descripteurs](posix/COMPTES-ET-DESCRIPTEURS.md)
reste applicable à Linux uniquement.

Pour l'exécution directe, préparer les arguments et l'environnement avec
`posix_préparer_image`, et le chemin avec `posix_préparer_chemin`, avant de
fourcher. `posix_exécuter_image` appelle `execve` et `posix_exécuter_fd`
appelle `execveat` sur l'objet ouvert ; aucun shell, aucune recherche dans
PATH et aucun héritage implicite de l'environnement. Une image n'est pas
une autorisation d'exécuter. Une exécution qui réussit ne revient pas,
et il faut traiter tout retour négatif ; les scripts peuvent échouer
avec `execveat` sur un descripteur CLOEXEC. Réserver une image par enfant,
limiter les appels dans un enfant issu d'un processus multithreadé aux
opérations sûres après fork, et vérifier chaque étape avant exec.
`posix_dupliquer` possède les sémantiques de dup2, distinctes de celles de
`posix_dupliquer_fd` (CLOEXEC). Bloquer les signaux dans les threads concernés
avant d'ouvrir un fd de signaux ; rétablir le masque lorsque nécessaire.

## Authentification (`std/auth/`, imports facultatifs)

- `std/auth/pam_linux.clr` : Linux-PAM (`libpam.so.0`), transactions,
  conversations, comptes, credentials, sessions, items et environnement.
- `std/auth/shadow_linux.clr` : ABI glibc des recherches shadow réentrantes.
- `std/auth/xcrypt_linux.clr` : `crypt_ra` de libxcrypt (`libcrypt.so.1`) ;
  l'algorithme est celui fourni par la bibliothèque locale, sans repli
  automatique. Le support yescrypt dépend du fournisseur.
- `std/auth/bsd_openbsd.clr` : liaison de `auth_userokay` pour OpenBSD,
  vérifiée en compilation croisée seulement ; ce n'est pas OpenPAM.

Lire le [contrat d'authentification](auth/README.md) avant toute utilisation :
gestion des pointeurs et des secrets, durée de la transaction PAM, contrôle
de compte et codes de retour. Aucun système complet d'autorisation d'accès
n'est fourni. Pas de garantie musl, édition de liens statique, OpenPAM
macOS/BSD ni de déploiement privilégié validé.

## Fichiers (`std/fichiers/fichier.clr`) et dossiers (`std/fichiers/dossier.clr`)

Dans `std/fichiers/fichier.clr`, `existe(chemin)` utilise `access` (POSIX) ou `_access` (Windows). Les autres opérations renvoient une union d'erreur `ErreurFichier`, à traiter avec `essayer` ou `attraper`.

- `lire_fichier(chemin)` lit par blocs de 4 Kio jusqu'à EOF et retourne une `Chaîne` sans validation UTF-8. Les flux sans taille connue sont acceptés.
- `lire_octets(chemin)` copie ces données dans une `Liste[n8]`.
- `écrire_octets(chemin, donnees)`, `écrire_fichier(chemin, texte)`, `ajouter_octets(chemin, donnees)` et `ajouter_fichier(chemin, texte)` écrivent ou ajoutent en mode binaire. Les erreurs de fermeture sont signalées.
- `copier_fichier(source, destination)` (en flux par blocs de 4 Kio), `renommer(ancien, nouveau)`, `supprimer_fichier(chemin)` et `taille_fichier(chemin)` (`ErreurFichier!n64` via `fseeko`/`ftello` ou `_fileno`/`_filelengthi64`).
- Dans `std/fichiers/dossier.clr` : `est_dossier(chemin)`, `lister_dossier(chemin)` (`ErreurFichier!Liste[Chaîne]`, sans `.` ni `..`), `dossier_courant()` (`~Chaîne`), `lire_lien(chemin)` (`~Chaîne`), `créer_dossier(chemin)`, `créer_dossiers(chemin)` (récursif), `supprimer_dossier(chemin)` et `dossier_temporaire()`.

Les chemins contenant un octet nul sont rejetés avant l'appel C. Les erreurs possibles sont `CheminInvalide`, `Ouverture`, `Lecture`, `Écriture`, `Fermeture`, `Création`, `Suppression` et `Renommage`.

## Motifs, regex et glob (`std/texte/motif.clr`)

Moteur NFA Thompson / PikeVM en Clair pur ($O(n \cdot m)$, résistant au ReDoS, zéro dépendance) offrant trois syntaxes compilées vers le même automate `Motif` :

- **`motif(expr)`** : expressions régulières compactes (`.`, `*`, `+`, `?`, `|`, `{m}`, `{m,}`, `{m,n}`, `^`, `$`, `\d`/`\D`, `\w`/`\W`, `\s`/`\S`, `[a-z]`, `[^...]`, `(groupe)`, `(?:...)`, `(?<nom>...)`).
- **`motif_lisible(dsl)`** : DSL lisible en français (espaces et commentaires `//` / `#` ignorés), avec `début`, `fin`, `chiffre(s)`, `lettre(s)`, `alphanum`/`mot`, `hex`, `espace(s)`, `tout`, `n_importe`, `parmi("...")`, `sauf("...")`, `'a'..'z'`, `"littéral"`, préfixes `?` / `plusieurs` / `N` / `N..M` / `N..*`, alternative `ou` et captures nommées `-> nom`.
- **`glob(patron)`** et **`correspond_glob(patron, texte)`** : motifs de chemins (`*`, `**/`, `**`, `?`, `[a-z]`, `[!a-z]`, `{a,b,c}`).
- **Opérations UFCS** : `correspond(texte)`, `contient(texte)`, `trouver(texte)` (`~Capture`), `trouver_tous(texte)`, `remplacer(texte, par)` (`$0`, `$1`..`$9`, `${nom}`, `$$`), `remplacer_premier(texte, par)`, `découper(texte)`, `cap.groupe(nom)`. Erreurs `ErreurMotif` (`Syntaxe`, `FinInattendue`, `ClasseInvalide`, `QuantificateurInvalide`, `GroupeInvalide`, `MotCleInconnu`).

```clair
fixe iso = motif_lisible("""
    début
    4 chiffres -> année "-" 2 chiffres -> mois "-" 2 chiffres -> jour
    fin
""") attraper _ { panique("motif invalide") }
fixe cap = selon iso.trouver("2026-12-29") {
    Présent(v) -> v
    _ -> panique("capture absente")
}
selon cap.groupe("année") {
    Présent(v) -> afficher(v)
    _ -> panique("année absente")
}
afficher(correspond_glob("src/**/*.clr", "src/a/b.clr"))
```

## Encodages et URL (`std/texte/encodage.clr`)

En Clair pur (erreurs `ErreurEncodage` : `Base64Invalide`, `HexInvalide`, `UrlInvalide`) :

- `base64_encoder(Liste[n8])`, `base64_encoder_texte(Chaîne)`, `base64_décoder(Chaîne)`, `base64_décoder_texte(Chaîne)` (RFC 4648).
- `base64url_encoder(Liste[n8])`, `base64url_décoder(Chaîne)` (alphabet `-`/`_`, sans remplissage obligatoire).
- `hex_encoder(Liste[n8])`, `hex_décoder(Chaîne)`.
- `url_encoder(Chaîne)`, `url_décoder(Chaîne)` (encodage pourcent RFC 3986).
- `analyser_url(Chaîne)` → `ErreurEncodage!Url` (`schéma`, `hôte`, `port: ~n64`, `chemin`, `requête: ~Chaîne`, `fragment: ~Chaîne`).

## Dates et heures (`std/systeme/date.clr`)

Calendrier grégorien civil UTC en Clair pur (algorithmes de Howard Hinnant, erreurs `ErreurDate` : `FormatInvalide`, `DateInvalide`) :

- `DateHeure` (`copie forme` : `année`, `mois`, `jour`, `heure`, `minute`, `seconde`).
- `est_bissextile(annee)`, `jours_dans_mois(annee, mois)`, `date_depuis_unix(ts)`, `vers_unix(d)`, `jour_semaine(d)` (`1` = lundi .. `7` = dimanche).
- `formater_date(d)`, `formater_iso8601(d)`, `analyser_iso8601(s)` (gère `YYYY-MM-DD`, `T`/` `, `Z` et décalages `±HH:MM` normalisés en UTC).
- `ajouter_secondes(d, delta)`, `ajouter_durée(d, duree: f64[s])` (accepte `2.0 h`, `30.0 min`, etc.), `différence_secondes(a, b)`.

## Arguments CLI (`std/systeme/cli.clr`)

Analyseur déclaratif en Clair pur (erreurs `ErreurCli` : `OptionInconnue`, `ValeurManquante`, `AideDemandée`) :

- `cli_spec(programme, description)`, `ajouter_drapeau(mut spec, nom_long, court: ~n8, description)`, `ajouter_option(mut spec, nom_long, court: ~n8, description)`, `texte_aide(spec)`.
- `analyser_cli(spec, args)` gère `--drapeau`, `--opt val`, `--opt=val`, `-f`, `-o val`, `--`, `-h`/`--aide`.
- Accès au résultat `CliResultat` : `a_drapeau`, `valeur_option`, `valeurs_option`, `positionnels`.

## Collections génériques (`std/donnees/liste.clr`, `std/donnees/file.clr`)

Les opérations sur `Liste[T]` ne modifient pas leur entrée. Les éléments retenus sont clonés ; les types possédés (chaînes, listes, formes) restent utilisables indépendamment dans la source. Les prédicats et comparateurs sont des fonctions Clair ordinaires, par exemple `fonc pair(x: e64) : bool { x % 2 == 0 }`. Les coûts ci-dessous comptent les éléments (sans le coût des callbacks ni le coût des clones d'objets imbriqués).

| Appel | Résultat / coût |
| --- | --- |
| `liste_tranche(xs, debut, fin)` | Copie de l’intervalle demi-ouvert `[debut, fin)` ; bornes limitées à la longueur ; intervalle inversé → vide. O(k) |
| `liste_concaténer(a, b)`, `liste_inverser(xs)` | Nouvelles listes, O(n+m) / O(n) |
| `liste_trouver(xs, predicat)` | Premier indice correspondant (`~n64`), O(n) au pire |
| `liste_compter(xs, predicat)` | Nombre de correspondances, O(n) |
| `liste_tous(xs, predicat)`, `liste_au_moins_un(xs, predicat)` | Tests à arrêt anticipé ; respectivement vrai et faux pour une liste vide |
| `liste_filtrer(xs, predicat)` | Nouvelle liste des correspondances, ordre conservé, O(n) |
| `liste_transformer[T,U](xs, f)` | Transformation de chaque élément vers un U, O(n) |
| `liste_réduire[T,U](xs, initial, f)` | Accumulateur U de gauche à droite ; renvoie initial si xs est vide, O(n) |
| `liste_trier(xs, avant)` | Tri fusion stable non destructif, O(n log n) comparaisons, O(n) éléments auxiliaires au plus et pile O(log n). `avant(a,b)` doit définir un ordre strict (faux pour deux éléments équivalents). |

Le compilateur peut inférer T à partir de la liste, mais pour une transformation vers un nouveau type U, indiquer explicitement les deux paramètres.

```clair
importer "std/donnees/liste.clr"
importer "std/donnees/file.clr"

fonc longueur_mot(s: Chaîne) : n64 { s.longueur() }
fonc avant(a: n64, b: n64) : bool { a < b }

fonc principal() : e64 {
    fixe mots: Liste[Chaîne] = ["abc", "a", "zz"]
    fixe tailles = liste_transformer[Chaîne, n64](mots, longueur_mot)
    fixe triees = liste_trier(tailles, avant)

    var file = file_nouvelle[n64]()
    pour x dans triees { file.enfiler(x) }
    selon file.défiler() {
        Présent(x) -> afficher(x)
        _ -> {}
    }
    0
}
```

`File[T]` est une file FIFO à deux piles : `file_nouvelle[T]()`, `enfiler(mut file, valeur)`, `défiler(mut file)` et `file_tête(file)` (`~T` ; `Aucun` si vide). La tête non destructive renvoie un clone. `file_longueur(file)` et `file_est_vide(file)` sont O(1). Insertion et retrait sont O(1) amorti par élément : chaque élément n'est transféré qu'une seule fois entre les deux piles. Le transfert d'une pile complète peut prendre O(n). Ne pas modifier directement les champs internes de la file. Pour une pile LIFO, les primitives `Liste.pousser` et `Liste.retirer` suffisent.

## CSV (`std/donnees/csv.clr`) et TOML (`std/donnees/toml.clr`)

- **`std/donnees/csv.clr`** (RFC 4180, erreurs `ErreurCsv` : `GuillemetNonFermé`, `Syntaxe`) : `analyser_csv(texte)`, `analyser_csv_sep(texte, sep)`, `csv_vers_texte(lignes)`, `csv_vers_texte_sep(lignes, sep)` (guillemets, `""`, champs multi-lignes, CRLF/LF).
- **`std/donnees/toml.clr`** (erreurs `ErreurToml` : `Syntaxe`, `FinInattendue`, `EchappementInvalide`, `NombreInvalide`, `CleDupliquee`) : `analyser_toml(texte)` → `DocumentToml` (commentaires `#`, `[section]`, `[a.b]`, clés pointées, `"..."` / `'...'`, entiers avec `_` et `0x`, flottants, booléens, tableaux multi-lignes avec virgule finale). Accesseurs : `toml_obtenir`, `toml_chaine`, `toml_entier`, `toml_flottant`, `toml_bool`, `toml_tableau`, `toml_val_*`.

## Aléatoire (`std/securite/aleatoire.clr`), processus (`std/systeme/processus.clr`), réseau (`std/reseau/reseau.clr`) et HTTP (`std/reseau/http.clr`)

- **`std/securite/aleatoire.clr`** : entropie CSPRNG OS (`arc4random_buf` sur macOS/BSD/Android, `getrandom` sous Linux, `SystemFunction036` sous Windows), `octets_aléatoires(n)`, `entier_aléatoire()`, `uuid_v4()`, et PRNG déterministe `xoshiro256**` (`Generateur`, `generateur_depuis_graine`, `generateur_aleatoire`, `suivant_n64`, `suivant_entre` sans biais modulo, `suivant_f64`, `suivant_bool`).
- **`std/systeme/processus.clr`** : `identifiant_processus()`, `exécuter_commande(cmd)` (`ErreurProcessus!SortieProcessus`), `exécuter_statut(cmd)` et `échapper_shell(arg)`.
- **`std/reseau/reseau.clr`** : TCP IPv4 client et serveur portables (syscalls directs sur Linux, POSIX et `ws2_32.dll` sous Windows) — `analyser_ipv4`, `résoudre_ipv4`, `tcp_connecter`, `tcp_écouter`, `tcp_accepter`, `tcp_définir_délai` (`SO_RCVTIMEO`/`SO_SNDTIMEO`), `tcp_écrire`, `tcp_écrire_texte`, `tcp_lire`, `tcp_lire_limite`, `tcp_lire_tout`, `tcp_lire_texte`, `tcp_lire_texte_limite`, `tcp_fermer`, `tcp_fermer_serveur`.
- **`std/reseau/http.clr`** : HTTP/1.1 durci (RFC 9110 / RFC 9112, sans TLS ; schémas non `http` → `ErreurHttp.ProtocoleNonSupporte`) — anti-injection CRLF, rejet strict `Content-Length` + `Transfer-Encoding` / doublons / obs-fold / LF isolé, décodage `chunked` protégé contre les débordements `n64`, délais et lectures bornées via `LimitesHttp` (`limites_http_defaut`, `construire_requete_http`, `analyser_requete_http[_avec_limites]`, `construire_reponse_http`, `analyser_reponse_http[_avec_limites]`, `http_requete[_avec_limites]`, `http_get`, `http_post`).

## Maths (`std/calcul/maths.clr`), table (`std/donnees/table.clr`), crypto (`std/securite/crypto.clr`), JSON/JSONC (`std/donnees/json.clr`) et zlib (`std/donnees/zlib.clr`)

- **`std/calcul/maths.clr`** : 100 % en Clair pur (zéro `libm`) — constantes (`PI`, `TAU`, `PI_SUR_2`, `PI_SUR_4`, `E`, `LN2`), prédicats IEEE-754 (`est_nan`, `est_infini`), arrondis (`tronquer`, `plancher`, `plafond`, `arrondir`), `racine`, trigonométrie (`sinus`, `cosinus`, `tangente`, `atan`, `atan2`), `exp`, `ln` et utilitaires (`abs_e64`, `abs_f64`, `min_*`, `max_*`, `borner_*`).
- **`std/donnees/table.clr`** : table de hachage `Table` (`Chaîne -> libre`, SipHash-2-4 avec clé aléatoire par table pour résister aux collisions adversariales) — `table_nouvelle()`, `table_avec_graine(k0, k1)`, `longueur()`, `est_vide()`, `mettre(mut, cle, val)`, `obtenir(cle)` (`~libre`), `contient(cle)`, `supprimer(mut, cle)`, `clés()`.
- **`std/securite/crypto.clr`** : `comparer_temps_constant[_texte]`, `siphash24[_texte]`, `sha256`, `sha256_hex`, `sha256_texte`, `sha512`, `sha512_hex`, `sha512_texte`, `sha1`, `sha1_hex`, `sha1_texte` (hérité), `hmac_sha256[_hex]`, `hmac_sha512[_hex]`, `hkdf_sha256[_extraire|_etendre]`, `pbkdf2_hmac_sha256`, `chacha20_xor`, `poly1305`, `chacha20_poly1305_chiffrer`, `chacha20_poly1305_dechiffrer`. Erreurs `ErreurCrypto` (`ParametreInvalide`, `AuthentificationEchouee`).
- **`std/donnees/json.clr`** : analyseur et sérialiseur JSON / JSONC (`//`, `/* ... */`, virgules finales, `\uXXXX`) — `ValeurJson`, `ErreurJson`, `analyser_json`, `json_champ`, `json_chaine`, `json_entier`, `json_flottant`, `json_bool`, `json_elements`, `json_vers_texte`.
- **`std/donnees/zlib.clr`** *(opt-in, non importé par `std/std.clr`)* : liaison `libz` (`compress`, `uncompress` avec croissance automatique jusqu'à 64 Mio, `crc32`) — `crc32`, `compresser_zlib`, `décompresser_zlib`.

## SHA-256 en flux, fichiers et effacement de tampon

`std/securite/crypto.clr` expose un contexte `Sha256` de taille fixe
initialisé par `sha256_nouveau()`. Ajouter les fragments avec
`sha256_ajouter(mut contexte, octets)`,
`sha256_ajouter_texte(mut contexte, texte)`, ou
`sha256_ajouter_prefixe(mut contexte, tampon, n)` pour ne traiter que les
octets effectivement lus d'un tampon réutilisé. Ce dernier refuse un
préfixe hors limites ou un flux trop long sans modifier l'état. Pour les
autres fonctions d'ajout, respecter la limite SHA-256 de 2^61 - 1 octets.
`sha256_finir(contexte)` renvoie le condensat binaire de 32 octets sans
modifier le contexte ; `sha256_vers_hex(condensat)` le convertit en texte.

```clair
importer "std/securite/crypto.clr"

fonc principal() : e64 {
    var contexte = sha256_nouveau()
    sha256_ajouter_texte(mut contexte, "ab")
    sha256_ajouter_texte(mut contexte, "c")
    afficher(sha256_vers_hex(sha256_finir(contexte)))
    0
}
```

L'import facultatif `std/securite/crypto_fichier.clr` (ancien alias
`std/crypto_fichier.clr`) fournit
`sha256_fichier(chemin): ErreurFichier![n8; 32]`. Lecture binaire par
blocs de 4 Kio et état SHA-256 fixe, sans seek ni chargement complet en
mémoire. Les erreurs d'ouverture, de lecture et de fermeture sont
propagées. L'empreinte décrit les octets lus d'une ouverture ; elle ne
prouve ni l'identité du chemin, ni l'immuabilité du fichier. Pour
l'exécution sécurisée, préférer vérifier et lire l'objet déjà ouvert.

`effacer_octets(mut secret: Liste[n8])` écrase les octets actifs en
place sans redimensionner la liste, via un appel C externe adapté à la
cible. Il n'efface ni le contenu retiré de la liste, ni ses anciennes
allocations, ni les autres copies (chaînes, registres, pile, etc.).
Cet utilitaire ne garantit pas à lui seul la confidentialité du secret.

## Concurrence native (`std/concurrence.clr`, facultatif)

L'import explicite `importer "std/concurrence.clr"` (non inclus dans `std/std.clr` afin d'éviter de lier `libpthread` dans les programmes mono-fils) fournit des primitives matérielles et des conteneurs sûrs partagés par comptage de références atomique (`partager` / `libérer`). Les opérations atomiques brutes (`Atomique.{charger,stocker,échanger,ajouter,comparer_échanger,barrière,pause}`) exigent un bloc `non_sûr` (`E0270`) et des accents stricts (`E0010`).

| Module | Types et fonctions principaux |
| --- | --- |
| `std/concurrence/atomique.clr` | `AtomiqueN64` (`atomique_n64`, `partager`, `charger`, `stocker`, `échanger`, `ajouter`, `soustraire`, `comparer_échanger`, `libérer`), `AtomiqueBool`. |
| `std/concurrence/verrou.clr` | `Verrou` (`verrou_nouveau`, `partager`, `verrouiller`, `essayer_verrouiller`, `déverrouiller`, `libérer`), `Mutuel[T]` (`mutuel_nouveau`, `mutuel_partager`, `mutuel_lire`, `mutuel_remplacer`, `mutuel_essayer_remplacer` retournant `~T` avec `⏳` si occupé, `mutuel_appliquer`, `mutuel_libérer`). |
| `std/concurrence/canal.clr` | `Canal[T]` MPMC borné ou non borné (`canal_nouveau`, `canal_borné`, `canal_partager`, `canal_envoyer`, `canal_essayer_envoyer` retournant `tri`, `canal_recevoir`, `canal_essayer_recevoir` retournant `Présent`/`⏳`/`Aucun`, `canal_fermer`, `canal_est_fermé`, `canal_longueur`, `canal_libérer`). |
| `std/concurrence/fil.clr` | `Fil[R]` (`fil_lancer`, `fil_joindre`, `fil_essayer_joindre` retournant `Présent`/`⏳`/`Aucun`, `fil_céder`), `GroupeAttente` (`groupe_attente_nouveau`, `ajouter`, `terminer`, `attendre`, `partager`, `libérer`), `Barrière` (`barrière_nouvelle`, `attendre`, `partager`, `libérer`). |

Sous-couche système : `std/os/{macos,linux,android,freebsd,netbsd,openbsd}/fil.clr` (`pthread`, `sched_yield`) et `std/os/windows/fil.clr` (`CreateThread`, `SRWLOCK`, `CONDITION_VARIABLE`).

## Vérifications supplémentaires

Sur Linux/glibc, avec le compilateur natif reconstruit et les bibliothèques
PAM/libxcrypt installées, exécuter :

```sh
CLAIR=/chemin/clair tests/posix/run.sh
CLAIR=/chemin/clair tests/posix/processus_linux.sh
CLAIR=/chemin/clair AUTH_YESCRYPT=1 tests/auth/run.sh
```

Le test yescrypt peut être omis sur une distribution qui ne fournit pas
cet algorithme. Les tests ne requièrent pas de privilèges ; ils ne lisent pas
les empreintes réelles de `/etc/shadow` et ne lancent pas de transaction
d'authentification réelle. La CI Linux exécute également ces tests sur
les deux architectures. Les tests de durcissement ELF sont exécutés
depuis Linux x86_64 par `python3 tests/hardening/check.py /chemin/clair`.
La garde de pile concerne Linux x86_64/glibc ; elle n'est pas encore
généralisée aux autres ABI ni associée à des protections complètes de
type CFI ou fortification libc.

## Contrats de précision, complexité et limites

| Module | Précision / garantie | Complexité | Limites par défaut et notes |
| --- | --- | --- | --- |
| `std/calcul/maths.clr` | Erreur `< 1e-12` sur `racine`, `sinus`, `cosinus`, `tangente`, `atan`, `atan2`, `exp`, `ln` (testée dans `std_maths_pur.clr`) | `O(1)` | Réduction rapide des angles `|x| >= 1e9` (précision réduite pour les très grands angles). `est_nan`/`est_infini` lisent directement les bits IEEE-754. |
| `std/texte/motif.clr` | Automate NFA sans retour arrière catastrophique | `O(n · m)` | Profondeur d'imbrication max. `64` (`(...)`, `{...}`), bornes `{m,n}` max. `256`. |
| `std/donnees/table.clr` | SipHash-2-4 avec clé aléatoire par table | `O(1)` amorti | Réindexation automatique à 70 % de charge (`table_avec_graine` pour les tests déterministes). |
| `std/reseau/http.clr` | RFC 9110 / 9112 (anti-CRLF, anti-smuggling `CL`/`TE`, vérifications `chunked` sans débordement) | `O(n)` | En-têtes `16 Kio` / `64` max., corps `10 Mio` max., délai `10 s` (configurables via `LimitesHttp`). Pas de TLS. |
| `std/donnees/json.clr`, `std/donnees/toml.clr` | Rejet des entrées malformées ou trop imbriquées | `O(n)` | Profondeur max. `128` (JSON) et `64` (TOML). |
| `std/securite/crypto.clr` | Vecteurs officiels NIST FIPS 180-4, RFC 2104/4231, RFC 5869, RFC 6070, RFC 8439, Aumasson–Bernstein | Linéaire | HKDF limité à `8 160` octets. Comparaison des tags en temps constant ; code non audité contre les canaux auxiliaires matériels/compilateur. |


## Algorithmes et tas génériques

`std/donnees/recherche.clr` : `liste_borne_inférieure`, `liste_borne_supérieure` et `liste_rechercher_triée` opèrent sur une liste pré-triée avec le même comparateur strict ; indices et plage égale en O(log n) comparaisons.

`std/donnees/tas.clr` : file de priorité `Tas[T]`, `tas_nouveau`, `tas_depuis_liste`, `tas_insérer`, `tas_extraire`, `tas_sommet`, `tas_longueur`, `tas_est_vide`. Construction O(n), insertion/extraction O(log n) comparaisons ; ordre strict au choix, égalités non stables, un tas vide renvoie `Aucun`. Le sommet est une copie indépendante, les charges possédées peuvent nécessiter une copie profonde.

## Calendrier et CLI : opérations vérifiées

`jour_ordinal`, `date_depuis_ordinal`, `vers_unix_vérifié` et `ajouter_secondes_vérifié` valident les dates et signalent les dépassements avec `ErreurCalendrier`. Les instants monotones ne se comparent qu'entre lectures d'une même horloge : ne pas les persister ni en déduire un timestamp Unix.

`analyser_cli_préfixe` analyse seulement les options précédant le premier argument positionnel, puis transmet ce dernier et sa suite sans réinterprétation (sous-commandes). `compter_drapeau` compte notamment les options répétées ou groupées, et `vérifier_spec_cli` signale la première définition invalide, réservée ou dupliquée. L'ancien `analyser_cli` accepte toujours les options intercalées.
