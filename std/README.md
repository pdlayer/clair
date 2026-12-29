# Bibliothèque standard de Clair

Les modules sont écrits en Clair et compilés avec le programme. Aucune dépendance à `libm` : `std/maths.clr` est intégralement en Clair pur. Sur Linux et Android, les appels système de `std/os/linux/*` (`getrandom`, `clock_gettime`, `nanosleep`, `faccessat`, `uname`, `statfs`, `openat`/`getdents64`/`getcwd`/`readlinkat`/`mkdirat`/`unlinkat`, `getpid`, sockets TCP) passent directement par `Sys.appel_système` (`syscall` / `svc #0`). Les autres opérations POSIX utilisent la bibliothèque C du système, et Windows utilise `msvcrt.dll` / `kernel32.dll` / `advapi32.dll` / `ws2_32.dll`.

```clair
importer "std/environnement.clr"
importer "std/texte.clr"
importer "std/fichier.clr"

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

Le raccourci `importer "std/std.clr"` charge tous les modules publics. Comme les autres imports Clair, ces déclarations partagent la portée globale. Les noms préfixés par `std_` sont réservés aux détails d'implémentation.

Le préfixe `std/` désigne le dossier `std` voisin du chemin d'invocation de Clair. Pour un binaire déplacé, un lien symbolique ou une commande sans chemin dans le PATH, préciser `--std /chemin/vers/std` avec `compiler` ou `vérifier`. Un import local dans un dossier du même nom s'écrit `importer "./std/local.clr"`.

## Texte (`std/texte.clr`)

Le module `std/octets.clr` fournit `contient_octet` et est inclus dans `std/texte.clr`. Les opérations portent sur des octets. La notation méthode fonctionne aussi pour les fonctions des autres modules.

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

## Nombres (`std/nombres.clr`)

| Appel | Résultat |
| --- | --- |
| `s.naturel()` / `n.décimal()` | Entier non signé strict (`~n64`) / texte décimal |
| `s.entier()` / `e.entier_texte()` | Entier signé strict (`~e64`, incl. `-9223372036854775808`) / texte décimal |
| `s.hexadécimal()` / `n.vers_hex()` | Entier hexadécimal strict (`~n64`) / texte hexadécimal minuscule |

## Chemins (`std/chemin.clr`)

- `séparateur_chemin()` (`\` sous Windows, `/` sinon), `est_absolu(chemin)`, `joindre_chemin(a, b)`, `dossier_parent(chemin)`, `nom_fichier(chemin)`, `extension(chemin)` (`~Chaîne`).
- Prend en charge les chemins POSIX (`/usr/bin`) et Windows (séparateur `\`, chemins mixtes `/`/`\`, lecteurs `C:\` / `C:/` / `C:rel`, chemins UNC `\\serveur\partage`), en préservant la racine lors des appels à `dossier_parent` et `nom_fichier`.

## Système

| Import | Contrat |
| --- | --- |
| `std/environnement.clr` | `variable(nom)` renvoie un `~Chaîne`. Une variable vide reste présente. `environnement(nom, defaut)` fournit une valeur de repli. |
| `std/terminal.clr` | `est_terminal(fd)`, `taille_terminal(fd)` (`~TailleTerminal` via `TIOCGWINSZ`), `activer_mode_brut(fd)` / `restaurer_terminal(fd, etat)` (`termios`), `lire_touche(fd)`, `installer_signal(sig, gestionnaire)` (`SIGINT`/`SIGTERM`/`SIGWINCH`), `dormir_ms(ms)` (`nanosleep`), `écrire_stdout(donnees)` (boucle `write`). |
| `std/identite.clr` | `systeme()` fournit les champs `hote`, `noyau` et `machine` de `uname`. |
| `std/materiel.clr` | `processeur()` (`~Chaîne`), `mémoire_totale()` (`~n64` en octets), `coeurs_cpu()` (`~n64`), `disque(chemin)` (`~Disque` avec `total` et `disponible` en octets via `statvfs`). |
| `std/temps.clr` | `secondes_unix()` et `depuis_démarrage()` renvoient des secondes entières en `~n64`. |

L’ancien import `std/systeme.clr` regroupe le texte, l’environnement, le terminal et l’identité. Les sources sous `interne/` et `os/` sont des détails d’implémentation.

Les modules de temps, matériel, terminal et dossiers sélectionnent leurs sources avec `{os}` selon la cible de compilation (`x86_64-macos`, `x86_64-linux`, `aarch64-linux`, `aarch64-macos`, `aarch64-android`, `aarch64-windows`, `x86_64-freebsd`, `aarch64-freebsd`, `x86_64-android`, `x86_64-netbsd`, `x86_64-openbsd`, `x86_64-windows`). Sur macOS, ils utilisent `sysctlbyname`, `statvfs`, `opendir`/`readdir` (suffixe `$INODE64` sur Intel) et l’horloge système. Sous Linux et Android, ils interrogent `/proc/cpuinfo`, `/proc/meminfo`, `statvfs`, `opendir`/`readdir` et `CLOCK_BOOTTIME`. Sous FreeBSD, ils utilisent `sysctlbyname` (`hw.model`, `hw.physmem`, `hw.ncpu`), `statvfs`, `opendir`/`readdir` et `CLOCK_UPTIME`. Sous NetBSD et OpenBSD, ils utilisent `sysctl` avec `CTL_HW`, `statvfs` et `CLOCK_MONOTONIC`. Sous Windows, ils appellent directement `kernel32.dll`, `advapi32.dll` et la bibliothèque C (`msvcrt.dll` sur x86_64, `ucrtbase.dll` sur ARM64) (`GetSystemInfo`, `GlobalMemoryStatusEx`, `RegGetValueA`, `GetDiskFreeSpaceExA`, `FindFirstFileA`, `GetTickCount64`, console Win32). Si une mesure est indisponible, la fonction renvoie `Aucun`.

## Fichiers (`std/fichier.clr`) et dossiers (`std/dossier.clr`)

Dans `std/fichier.clr`, `existe(chemin)` utilise `access` (POSIX) ou `_access` (Windows). Les autres opérations renvoient une union d'erreur `ErreurFichier`, à traiter avec `essayer`, `attraper` ou les visages (`@(T_T)`, `@(^_^)`, `@(>_<)`, `@(-_-)`, `@(o_O)`).

- `lire_fichier(chemin)` lit par blocs de 4 Kio jusqu'à EOF et retourne une `Chaîne` sans validation UTF-8. Les flux sans taille connue sont acceptés.
- `lire_octets(chemin)` copie ces données dans une `Liste[n8]`.
- `écrire_octets(chemin, donnees)`, `écrire_fichier(chemin, texte)`, `ajouter_octets(chemin, donnees)` et `ajouter_fichier(chemin, texte)` écrivent ou ajoutent en mode binaire. Les erreurs de fermeture sont signalées.
- `copier_fichier(source, destination)` (en flux par blocs de 4 Kio), `renommer(ancien, nouveau)`, `supprimer_fichier(chemin)` et `taille_fichier(chemin)` (`ErreurFichier!n64` via `fseeko`/`ftello` ou `_fseeki64`/`_ftelli64`).
- Dans `std/dossier.clr` : `est_dossier(chemin)`, `lister_dossier(chemin)` (`ErreurFichier!Liste[Chaîne]`, sans `.` ni `..`), `dossier_courant()` (`~Chaîne`), `lire_lien(chemin)` (`~Chaîne`), `créer_dossier(chemin)`, `créer_dossiers(chemin)` (récursif), `supprimer_dossier(chemin)` et `dossier_temporaire()`.

Les chemins contenant un octet nul sont rejetés avant l'appel C. Les erreurs possibles sont `CheminInvalide`, `Ouverture`, `Lecture`, `Écriture`, `Fermeture`, `Création`, `Suppression` et `Renommage`.

## Motifs, regex et glob (`std/motif.clr`)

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
""") @(^_^)
fixe cap = iso.trouver("2026-12-29") @(^_^)
afficher(cap.groupe("année") @(^_^))
afficher(correspond_glob("src/**/*.clr", "src/a/b.clr"))
```

## Encodages et URL (`std/encodage.clr`)

En Clair pur (erreurs `ErreurEncodage` : `Base64Invalide`, `HexInvalide`, `UrlInvalide`) :

- `base64_encoder(Liste[n8])`, `base64_encoder_texte(Chaîne)`, `base64_décoder(Chaîne)`, `base64_décoder_texte(Chaîne)` (RFC 4648).
- `base64url_encoder(Liste[n8])`, `base64url_décoder(Chaîne)` (alphabet `-`/`_`, sans remplissage obligatoire).
- `hex_encoder(Liste[n8])`, `hex_décoder(Chaîne)`.
- `url_encoder(Chaîne)`, `url_décoder(Chaîne)` (encodage pourcent RFC 3986).
- `analyser_url(Chaîne)` → `ErreurEncodage!Url` (`schéma`, `hôte`, `port: ~n64`, `chemin`, `requête: ~Chaîne`, `fragment: ~Chaîne`).

## Dates et heures (`std/date.clr`)

Calendrier grégorien civil UTC en Clair pur (algorithmes de Howard Hinnant, erreurs `ErreurDate` : `FormatInvalide`, `DateInvalide`) :

- `DateHeure` (`copie forme` : `année`, `mois`, `jour`, `heure`, `minute`, `seconde`).
- `est_bissextile(annee)`, `jours_dans_mois(annee, mois)`, `date_depuis_unix(ts)`, `vers_unix(d)`, `jour_semaine(d)` (`1` = lundi .. `7` = dimanche).
- `formater_date(d)`, `formater_iso8601(d)`, `analyser_iso8601(s)` (gère `YYYY-MM-DD`, `T`/` `, `Z` et décalages `±HH:MM` normalisés en UTC).
- `ajouter_secondes(d, delta)`, `ajouter_durée(d, duree: f64[s])` (accepte `2.0 h`, `30.0 min`, etc.), `différence_secondes(a, b)`.

## Arguments CLI (`std/cli.clr`)

Analyseur déclaratif en Clair pur (erreurs `ErreurCli` : `OptionInconnue`, `ValeurManquante`, `AideDemandée`) :

- `cli_spec(programme, description)`, `ajouter_drapeau(mut spec, nom_long, court: ~n8, description)`, `ajouter_option(mut spec, nom_long, court: ~n8, description)`, `texte_aide(spec)`.
- `analyser_cli(spec, args)` gère `--drapeau`, `--opt val`, `--opt=val`, `-f`, `-o val`, `--`, `-h`/`--aide`.
- Accès au résultat `CliResultat` : `a_drapeau`, `valeur_option`, `valeurs_option`, `positionnels`.

## CSV (`std/csv.clr`) et TOML (`std/toml.clr`)

- **`std/csv.clr`** (RFC 4180, erreurs `ErreurCsv` : `GuillemetNonFermé`, `Syntaxe`) : `analyser_csv(texte)`, `analyser_csv_sep(texte, sep)`, `csv_vers_texte(lignes)`, `csv_vers_texte_sep(lignes, sep)` (guillemets, `""`, champs multi-lignes, CRLF/LF).
- **`std/toml.clr`** (erreurs `ErreurToml` : `Syntaxe`, `FinInattendue`, `EchappementInvalide`, `NombreInvalide`, `CleDupliquee`) : `analyser_toml(texte)` → `DocumentToml` (commentaires `#`, `[section]`, `[a.b]`, clés pointées, `"..."` / `'...'`, entiers avec `_` et `0x`, flottants, booléens, tableaux multi-lignes avec virgule finale). Accesseurs : `toml_obtenir`, `toml_chaine`, `toml_entier`, `toml_flottant`, `toml_bool`, `toml_tableau`, `toml_val_*`.

## Aléatoire (`std/aleatoire.clr`), processus (`std/processus.clr`), réseau (`std/reseau.clr`) et HTTP (`std/http.clr`)

- **`std/aleatoire.clr`** : entropie CSPRNG OS (`arc4random_buf` sur macOS/BSD/Android, `getrandom` sous Linux, `SystemFunction036` sous Windows), `octets_aléatoires(n)`, `entier_aléatoire()`, `uuid_v4()`, et PRNG déterministe `xoshiro256**` (`Generateur`, `generateur_depuis_graine`, `generateur_aleatoire`, `suivant_n64`, `suivant_entre` sans biais modulo, `suivant_f64`, `suivant_bool`).
- **`std/processus.clr`** : `identifiant_processus()`, `exécuter_commande(cmd)` (`ErreurProcessus!SortieProcessus`), `exécuter_statut(cmd)` et `échapper_shell(arg)`.
- **`std/reseau.clr`** : TCP IPv4 client et serveur portables (syscalls directs sur Linux, POSIX et `ws2_32.dll` sous Windows) — `analyser_ipv4`, `résoudre_ipv4`, `tcp_connecter`, `tcp_écouter`, `tcp_accepter`, `tcp_définir_délai` (`SO_RCVTIMEO`/`SO_SNDTIMEO`), `tcp_écrire`, `tcp_écrire_texte`, `tcp_lire`, `tcp_lire_limite`, `tcp_lire_tout`, `tcp_lire_texte`, `tcp_lire_texte_limite`, `tcp_fermer`, `tcp_fermer_serveur`.
- **`std/http.clr`** : HTTP/1.1 durci (RFC 9110 / RFC 9112, sans TLS ; schémas non `http` → `ErreurHttp.ProtocoleNonSupporte`) — anti-injection CRLF, rejet strict `Content-Length` + `Transfer-Encoding` / doublons / obs-fold / LF isolé, décodage `chunked` protégé contre les débordements `n64`, délais et lectures bornées via `LimitesHttp` (`limites_http_defaut`, `construire_requete_http`, `analyser_requete_http[_avec_limites]`, `construire_reponse_http`, `analyser_reponse_http[_avec_limites]`, `http_requete[_avec_limites]`, `http_get`, `http_post`).

## Maths (`std/maths.clr`), table (`std/table.clr`), crypto (`std/crypto.clr`), JSON/JSONC (`std/json.clr`) et zlib (`std/zlib.clr`)

- **`std/maths.clr`** : 100 % en Clair pur (zéro `libm`) — constantes (`PI`, `TAU`, `PI_SUR_2`, `PI_SUR_4`, `E`, `LN2`), prédicats IEEE-754 (`est_nan`, `est_infini`), arrondis (`tronquer`, `plancher`, `plafond`, `arrondir`), `racine`, trigonométrie (`sinus`, `cosinus`, `tangente`, `atan`, `atan2`), `exp`, `ln` et utilitaires (`abs_e64`, `abs_f64`, `min_*`, `max_*`, `borner_*`).
- **`std/table.clr`** : table de hachage `Table` (`Chaîne -> libre`, SipHash-2-4 avec clé aléatoire par table pour résister aux collisions adversariales) — `table_nouvelle()`, `table_avec_graine(k0, k1)`, `longueur()`, `est_vide()`, `mettre(mut, cle, val)`, `obtenir(cle)` (`~libre`), `contient(cle)`, `supprimer(mut, cle)`, `clés()`.
- **`std/crypto.clr`** : `comparer_temps_constant[_texte]`, `siphash24[_texte]`, `sha256`, `sha256_hex`, `sha256_texte`, `sha512`, `sha512_hex`, `sha512_texte`, `sha1`, `sha1_hex`, `sha1_texte` (hérité), `hmac_sha256[_hex]`, `hmac_sha512[_hex]`, `hkdf_sha256[_extraire|_etendre]`, `pbkdf2_hmac_sha256`, `chacha20_xor`, `poly1305`, `chacha20_poly1305_chiffrer`, `chacha20_poly1305_dechiffrer`. Erreurs `ErreurCrypto` (`ParametreInvalide`, `AuthentificationEchouee`).
- **`std/json.clr`** : analyseur et sérialiseur JSON / JSONC (`//`, `/* ... */`, virgules finales, `\uXXXX`) — `ValeurJson`, `ErreurJson`, `analyser_json`, `json_champ`, `json_chaine`, `json_entier`, `json_flottant`, `json_bool`, `json_elements`, `json_vers_texte`.
- **`std/zlib.clr`** *(opt-in, non importé par `std/std.clr`)* : liaison `libz` (`compress`, `uncompress` avec croissance automatique jusqu'à 64 Mio, `crc32`) — `crc32`, `compresser_zlib`, `décompresser_zlib`.

## Contrats de précision, complexité et limites

| Module | Précision / garantie | Complexité | Limites par défaut et notes |
| --- | --- | --- | --- |
| `std/maths.clr` | Erreur `< 1e-12` sur `racine`, `sinus`, `cosinus`, `tangente`, `atan`, `atan2`, `exp`, `ln` (testée dans `std_maths_pur.clr`) | `O(1)` | Réduction rapide des angles `|x| >= 1e9` (précision réduite pour les très grands angles). `est_nan`/`est_infini` lisent directement les bits IEEE-754. |
| `std/motif.clr` | Automate NFA sans retour arrière catastrophique | `O(n · m)` | Profondeur d'imbrication max. `64` (`(...)`, `{...}`), bornes `{m,n}` max. `256`. |
| `std/table.clr` | SipHash-2-4 avec clé aléatoire par table | `O(1)` amorti | Réindexation automatique à 70 % de charge (`table_avec_graine` pour les tests déterministes). |
| `std/http.clr` | RFC 9110 / 9112 (anti-CRLF, anti-smuggling `CL`/`TE`, vérifications `chunked` sans débordement) | `O(n)` | En-têtes `16 Kio` / `64` max., corps `10 Mio` max., délai `10 s` (configurables via `LimitesHttp`). Pas de TLS. |
| `std/json.clr`, `std/toml.clr` | Rejet des entrées malformées ou trop imbriquées | `O(n)` | Profondeur max. `128` (JSON) et `64` (TOML). |
| `std/crypto.clr` | Vecteurs officiels NIST FIPS 180-4, RFC 2104/4231, RFC 5869, RFC 6070, RFC 8439, Aumasson–Bernstein | Linéaire | HKDF limité à `8 160` octets. Comparaison des tags en temps constant ; code non audité contre les canaux auxiliaires matériels/compilateur. |
