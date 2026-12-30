<p align="center">
  <img src="assets/logo.svg" width="96" alt="Clair">
</p>

<h1 align="center">Clair</h1>

<p align="center">
  Langage système à mémoire sûre en français — compilateur auto-hébergé vers x86_64 et AArch64, sans outil externe.
</p>

<p align="center">
  <code>x86_64-macos (Mach-O)</code> ·
  <code>x86_64-linux (ELF64)</code> ·
  <code>aarch64-linux (ELF64)</code> ·
  <code>aarch64-macos (Mach-O)</code> ·
  <code>aarch64-android (ELF64)</code> ·
  <code>aarch64-windows (PE32+)</code> ·
  <code>aarch64-freebsd (ELF64)</code> ·
  <code>x86_64-android (ELF64)</code> ·
  <code>x86_64-netbsd (ELF64)</code> ·
  <code>x86_64-openbsd (ELF64)</code> ·
  <code>x86_64-freebsd (ELF64)</code> ·
  <code>x86_64-windows (PE32+)</code> ·
  <code>Auto-hébergé</code> ·
  <code>Zéro outil externe</code> ·
  <code>252/252 tests</code>
</p>

<p align="center">
  <a href="https://github.com/pdlayer/clair/actions/workflows/ci.yml"><img src="https://github.com/pdlayer/clair/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

## Aperçu

```clair
((( Un avant-goût de Clair — unités, motifs d'octets, pipeline, visages, libre et tri )))

unité 💰

fonc doubler(x: e64) : e64 { x * 2 }

fonc analyser_trame(paquet: Liste[n8]) : e64 {
    selon paquet {
        [0xCA, 0xFE, version: Grand[n16], corps..] -> {
            afficher(version.natif())
            corps.longueur() comme e64
        }
        [..] -> 0
    }
}

fonc decrire(v) {
    selon v {
        e64 n -> afficher(n)
        Chaîne s -> afficher(s)
        ✅ -> afficher("oui")
        ❌ -> afficher("non")
        ⏳ -> afficher("en attente")
        _ -> afficher("autre")
    }
}

fonc principal() : e64 {
    fixe d = 120.0 m
    fixe t = 4.0 s
    afficher(d / t)

    fixe budget: e64[💰] = 42 💰
    afficher(budget)

    fixe trame: Liste[n8] = [0xCA, 0xFE, 0x00, 0x02, 10, 20, 30]
    fixe taille = analyser_trame(trame)
    taille |> doubler |> afficher

    fixe octet = n8.essayer_depuis(42)
    si octet @(o_O) { afficher(octet @(^_^)) } sinon { afficher("invalide") } ❓ { afficher("inconnu") }

    fixe melange = [1, "bonjour", ✅, ⏳]
    pour elem dans melange { decrire(elem) }

    fixe statut: tri = ❓
    si statut { afficher("prêt") } sinon { afficher("non") } ❓ { afficher("incertain") }
    0
}
```

## Pourquoi Clair ?

- **Auto-hébergé à point fixe** : l'intégralité du compilateur (`src/*.clr`) est écrite en Clair et se reproduit bit à bit (`s2 == s3`).
- **Zéro chaîne d'outils externe** : encodage direct x86_64 et AArch64, émission native **Mach-O** (signature SHA-256 `LC_CODE_SIGNATURE`), **ELF64** Linux, Android, NetBSD et OpenBSD PIE / `.so`, **ELF64** FreeBSD (`EI_OSABI=9`, `PT_NOTE`, `libc.so.7`) et **PE32+** Windows `.exe` / `.dll` (Win64 ABI, IDT/ILT/IAT, Export Directory triée, `__clair_chkstk`) — sans `clang`, `as`, `ld` ni `codesign`.
- **Mémoire sûre sans GC** : propriété déterministe **Ombres & Cristaux** (sans `.cloner()` routinier), libération RAII automatique, audit d'allocations via `--vérifier-mémoire`, et contrats statiques `@sans_évasion`, `@sans_allocation`, `@sans_copie`, `@pile`.
- **Français strict & expressif** : diacritiques obligatoires (`unité`, `non_sûr`, `Chaîne`, erreurs `E0010`), commentaires imbriqués `((( ... )))`, alias emoji natifs (`✅`, `❌`, `❓`, `⚡`, `⏳`, `⚠️`, `☢️`, `💥`) et **visages** ASCII postfixes (`@(o_O)`, `@(^_^)`, `@(T_T)`, `@(-_-)`, `@(>_<)`).

## Utilisation

Le fichier `./clair` suivi par Git est une amorce historique Mach-O x86_64. Recompiler les sources avant d'utiliser les nouvelles fonctionnalités : `make bootstrap` produit le point fixe dans `build/s3/clair` sans remplacer l’amorce. Sur un autre système, fournir une amorce native compatible (`make bootstrap BOOTSTRAP=/chemin/vers/clair`). Les exemples suivants utilisent le compilateur reconstruit depuis la racine du dépôt.

```sh
# Exécutable natif (cible par défaut détectée via Sys.os())
./build/s3/clair compiler fichier.clr -o sortie
./build/s3/clair compiler fichier.clr -o sortie --vérifier-mémoire

# Compilation croisée
./build/s3/clair compiler fichier.clr -o sortie --cible x86_64-linux
./build/s3/clair compiler fichier.clr -o sortie-linux-arm64 --cible aarch64-linux
./build/s3/clair compiler fichier.clr -o sortie-macos-arm64 --cible aarch64-macos
./build/s3/clair compiler fichier.clr -o sortie-android --cible aarch64-android
./build/s3/clair compiler fichier.clr -o sortie-arm64.exe --cible aarch64-windows
./build/s3/clair compiler fichier.clr -o sortie-aarch64-freebsd --cible aarch64-freebsd
./build/s3/clair compiler fichier.clr -o sortie-x86_64-android --cible x86_64-android
./build/s3/clair compiler fichier.clr -o sortie-x86_64-netbsd --cible x86_64-netbsd
./build/s3/clair compiler fichier.clr -o sortie-x86_64-openbsd --cible x86_64-openbsd
./build/s3/clair compiler fichier.clr -o sortie --cible x86_64-freebsd
./build/s3/clair compiler fichier.clr -o sortie.exe --cible x86_64-windows

# Bibliothèques partagées (Mach-O .dylib / ELF64 .so / PE32+ .dll)
./build/s3/clair compiler bib.clr -o libbib.dylib --dylib [--nom-install <nom>]
./build/s3/clair compiler bib.clr -o libbib.so --cible x86_64-linux --so [--soname <nom>]
./build/s3/clair compiler bib.clr -o libbib.so --cible x86_64-freebsd --so [--soname <nom>]
./build/s3/clair compiler bib.clr -o bib.dll --cible x86_64-windows --dll
./build/s3/clair compiler prog.clr -o prog -L <dossier> -l <bib>

# Analyse sans génération de binaire
./build/s3/clair vérifier fichier.clr [--cible <x86_64-macos|x86_64-linux|aarch64-linux|aarch64-macos|aarch64-android|aarch64-windows|x86_64-freebsd|aarch64-freebsd|x86_64-android|x86_64-netbsd|x86_64-openbsd|x86_64-windows>]
```

Lancer l'exemple complet :

```sh
./build/s3/clair compiler examples/calculatrice.clr --std std -o /tmp/calculatrice --vérifier-mémoire
/tmp/calculatrice
```

L'aide CLI s'affiche sans arguments (`./build/s3/clair`).

### Bibliothèque standard

Importer la [bibliothèque standard](std/README.md) avec `importer "std/std.clr"` ou choisir les modules utiles.

Les modules sont classés par domaine : [texte](std/texte/), [fichiers](std/fichiers/), [système](std/systeme/), [données](std/donnees/), [réseau](std/reseau/), [calcul](std/calcul/), [sécurité](std/securite/) et [concurrence](std/concurrence/). Par exemple, `importer "std/fichiers/chemin.clr"` charge les opérations de chemin POSIX et Windows. Les anciens imports plats comme `std/chemin.clr` restent compatibles. La liaison à zlib (`std/donnees/zlib.clr`) et la concurrence native (`std/concurrence.clr` : `AtomiqueN64`, `Verrou`, `Mutuel[T]`, `Canal[T]` avec sémantique ternaire `⏳`, `Fil[R]`, `GroupeAttente`, `Barrière`) restent facultatives afin de ne pas alourdir les binaires mono-fils.

Garder le dossier `std` à côté de l’exécutable Clair ou passer `--std <dossier>` à `compiler` et `vérifier` (avec `build/s3/clair`, utiliser `--std std` depuis la racine). Dans un import, `{os}` est remplacé par `macos`, `linux`, `android`, `freebsd`, `netbsd`, `openbsd` ou `windows` selon la cible. Par exemple, `importer "std/os/{os}/materiel.clr"` charge uniquement l'implémentation correspondant à `--cible`.

### Modules et facettes

Un module déclare son interface publique par **facettes**. Une facette est un ensemble nommé de déclarations autorisées à l'importation, pas une copie du module ni un objet à l'exécution.

```clair
((( compteur.clr )))
module compteur

facette lecture { courant }
facette écriture { incrémenter }

statique mut valeur: e64 = 0
fonc courant() : e64 { valeur }
fonc incrémenter(delta: e64) { valeur += delta }
```

```clair
((( principal.clr )))
importer "compteur.clr".lecture comme Lecture
importer "compteur.clr".écriture comme Ecriture

fonc principal() : e64 {
    Ecriture.incrémenter(42)
    afficher(Lecture.courant()) ((( 42 )))
    0
}
```

- `module Nom` est la première déclaration du fichier. Les blocs `facette nom { ... }` déclarent les membres visibles ; un nom peut apparaître dans plusieurs facettes.
- Les autres déclarations restent privées, même si elles sont nécessaires à l'implémentation des fonctions publiques. Les alias sont locaux au fichier importateur. Une facette ne réexporte pas implicitement les imports du module.
- Deux alias du même fichier partagent les identités des types, fonctions et statiques. Deux fichiers différents gardent des identités distinctes, même si leurs membres portent les mêmes noms.
- Les membres s'emploient avec le préfixe de l'alias : `Alias.f(...)`, `Alias.Constante`, `Alias.Type` pour un type, `Alias.Type(...)` pour un constructeur. Les déclarations génériques conservent leurs arguments de type, comme `Alias.Type[T]` et `Alias.f[Autre.Type](...)`. Les constantes de taille de tableau `[n8; Alias.TAILLE]` et les unités qualifiées `f64[Alias.unité]` sont utilisables dans le code qui les importe.
- Une facette inexistante, un membre privé, un conflit d'alias et un import direct sans facette d'un module sont des erreurs de compilation, signalées également par `vérifier`. Les alias ne peuvent pas être masqués par des variables, paramètres ou paramètres génériques locaux.
- Les déclarations internes d'un même module doivent avoir des noms distincts : les surcharges de nom dans un module ne sont pas admises. Un appel sous forme de méthode (UFCS) qui entre en collision avec une méthode intégrée, par exemple `s.longueur()` lorsqu'une fonction `longueur` est déclarée dans le même module, est refusé. Utiliser l'appel explicite `longueur(s)` pour désigner la fonction du module.
- Les facettes contrôlent les noms accessibles dans le code Clair, et non les symboles de liaison de l'ABI C. Les noms des fonctions exportées en C doivent donc rester uniques entre tous les fichiers du programme.
- Les fichiers sans `module` conservent les imports historiques `importer "fichier.clr"` : leurs déclarations partagent la portée globale, comme la bibliothèque standard actuelle. Les chemins relatifs et le préfixe `std/` restent inchangés.

Exemple complet : [`examples/facettes/`](examples/facettes/). On peut le compiler avec `./build/s3/clair compiler examples/facettes/principal.clr -o demo`.

## Tour des fonctionnalités

### Logique de Belnap (`belnap`), logique floue de Lotfi Zadeh (`flou`) et tour de Cayley–Dickson (`complexe` → `sexagintaquatornion`)

Trois primitives mathématiques sont intégrées directement dans le compilateur (`src/`) :

- **Logique de Belnap (`belnap`, 1 octet)** : 4 valeurs (`vrai`/`✅`, `faux`/`❌`, `inconnu`/`❓`, `conflit`/`⚡`), treillis logique (`et`, `ou`, `non`) et treillis d'information (`.fusion(b)`, `.consensus(b)`, `.conflation()`), prédicats `.est_conflit()`, `.est_connu()`, exhaustivité `E0230` dans `selon` et `si ... sinon ... ❓ ... ⚡ ...`.
- **Logique floue de Lotfi Zadeh (`flou`, 8 octets, borné dans `[0, 1]`)** : constructeurs `flou(x)`, `flou.vrai()`, `flou.faux()`, `flou.neutre()`, `flou.triangle(x, a, b, c)`, `flou.trapèze(x, a, b, c, d)` ; opérateurs Zadeh (`et` = min, `ou` = max, `non` = `1 - x`) ; t-normes/s-normes et implications (`.lukasiewicz_et`, `.lukasiewicz_ou`, `.produit_et`, `.somme_ou`, `.implique`, `.implique_zadeh`) ; modificateurs `.très()` / `.assez()` et défuzzification `.seuil(s)` / `.valeur()`.
- **Tour de Cayley–Dickson complète (2D → 64D : $\mathbb{C}$, $\mathbb{H}$, $\mathbb{O}$, $\mathbb{S}$, 32D, 64D)** : types natifs `complexe` (`ℂ`, 16 octets, 2 × `f64`), `quaternion` (`ℍ`, 32 octets, 4 × `f64`), `octonion` (`𝕆`, 64 octets, 8 × `f64`), `sédénion` (`𝕊`, 128 octets, 16 × `f64`, `sedenion` -> `E0010`), `trigintaduonion` (`𝕋`, 256 octets, 32 × `f64`) et `sexagintaquatornion` (`𝕏`, 512 octets, 64 × `f64`). Alias Unicode natifs dans le lexeur : `ℕ` = `n64`, `ℤ` = `e64`, `ℝ` = `f64`, `ℂ` = `complexe`, `ℍ` = `quaternion`, `𝕆` = `octonion`, `𝕊` = `sédénion`, `𝕋` = `trigintaduonion`, `𝕏` = `sexagintaquatornion` (utilisables partout : annotations, constructeurs, méthodes statiques, `comme`, génériques, `taille_de`). Constructeurs `<type>(e0..eN)`, `.zéro()`, `.réel(r)`, `.base(k)`, `.paire(p, q)` (doublement de Cayley–Dickson à partir de deux demi-algèbres) et `ℂ.i()` / `complexe.i()` ; arithmétique native (`+`, `-`, `*`, `/`, unaire `-`, multiplication scalaire, `==`, `!=`) ; plongements explicites `comme` (`ℂ` → `ℍ` → `𝕆` → `𝕊` → `𝕋` → `𝕏`) ; méthodes `.conjugué()`, `.norme()`, `.norme2()`, `.module()`, `.normaliser()`, `.inverse()`, `.réel()`, `.imaginaire()`, `.composante(i)`, `.commutateur(b)` et `.associateur(b, c)` (diviseurs de zéro, non-alternativité et flexibilité jusqu'à 64D).

```clair
fixe b: belnap = vrai.fusion(faux)                 ((( ⚡ conflit )))
fixe s = si b { "V" } sinon { "F" } ❓ { "N" } ⚡ { "B" }

fixe chaud: flou = flou.triangle(15.0, 0.0, 10.0, 20.0)
fixe note = (chaud et flou(0.8)).très()

fixe z: ℂ = ℂ(3.0, 4.0)
fixe q = z comme ℍ
fixe e1 = 𝕆.base(1)
fixe e2 = 𝕆.base(2)
fixe e4 = 𝕆.base(4)
afficher(e1.associateur(e2, e4))                  ((( non nul : non associatif ! )))
afficher((𝕊.base(3) + 𝕊.base(10)) * (𝕊.base(6) - 𝕊.base(15)))
```

### Chaînes brutes et octets

Les triples guillemets conservent chaque octet, y compris les espaces, les retours à la ligne et les barres obliques inverses. Le premier groupe de trois guillemets ferme la chaîne (`E0005` si absent). Dans une chaîne ordinaire, `\xHH` insère un octet sans conversion UTF-8 et exige exactement deux chiffres hexadécimaux (`E0004`).

```clair
fixe dessin = """ /\
/__\"""
écrire("\x1b[36m")
écrire(dessin)
afficher("\x1b[0m")
```

### Syntaxe Clair, `tri` et typage graduel (`libre`)

- Liaisons `fixe` (immuable) / `var` (mutable), types `forme` et `choix`, génériques utilisateur monomorphisés (`forme Paire[A, B]`, `choix Resultat[T, E]`, `fonc identite[T](x: T) : T`) et génériques intégrés (`Liste[T]`, `Boîte[T]`, `Grand[T]`, `Petit[T]`, `Ptr[T]`, `PtrMut[T]`).
- Construction nommée `Point(x: 3.0, y: 4.0)`, chemins avec `.` (`Liste.nouvelle()`, `Couleur.Rouge`), variantes courtes `.Rouge` / `.Rgb(...)`, branches `selon` avec `->`.
- Logique ternaire native `tri` (`✅` / `❌` / `❓`) et type optionnel `~T` (`Présent` / `Aucun` / `⏳`).
- Typage graduel `libre` (32 octets étiquetés, RAII sans GC) pour les paramètres, retours et listes hétérogènes non annotés ; les valeurs annotées restent strictement statiques et natives.

### Visages (`@(x_y)`)

Opérateurs postfixes ASCII sur les valeurs optionnelles (`~T`) et les unions d'erreur (`E!T`). L'œil gauche règle le cas absent / erreur (`Aucun` ou erreur `E!T`), l'œil droit règle `Attente` (`~T` uniquement). Les yeux admis sont `^` (affirmer), `-` (ignorer), `T` (propager) et `>` à gauche / `<` à droite (paniquer), plus la forme spéciale `@(o_O)` :

| Visage | Rôle |
| --- | --- |
| `@(o_O)` | Observe en `tri` (`vrai` / `faux` / `inconnu`) sans consommer la valeur |
| `@(^_^)` | Assertion de succès : renvoie la valeur ou panique |
| `@(>_<)` / `@(>_<)("msg")` | Panique avec un message littéral optionnel |
| `@(T_T)` | Propagation anticipée (comme `essayer`), vers `~T` ou `E!T` compatible |
| `@(-_-)` | Absorption en `~T` (`E!T` → `~T`, ou neutralisation en `Aucun`) |
| `@(>_T)`, `@(T_<)`, `@(-_T)`, `@(T_-)` | Réactions asymétriques sur `~T` (œil gauche = `Aucun`, œil droit = `Attente`) |

Sur `~T`, toute paire d'yeux est valide. Sur `E!T`, les deux yeux doivent être symétriques (sinon `E0310`). Les temporaires transfèrent leur charge sans clonage, et les visages sont compatibles avec `@sans_allocation`, `@sans_copie` et `@pile`.

Diagnostics associés : `E0110` (visage invalide, incomplet ou message non littéral), `E0310` (source non `~T`/`E!T` ou visage asymétrique sur `E!T`), `E0311` (propagation incompatible avec le type de retour), `E0312` (type de résultat incompatible).

```clair
@sans_allocation @pile(4 Ko)
fonc relayer(ok: bool) : E!e64 {
    lire(ok) @(T_T) * 2
}

fonc attendre(x: ~e64) : ~e64 {
    fixe n = x @(>_T)                    ((( panique sur Aucun, propage Attente )))
    Présent(n + 1)
}

fonc filtrer(x: ~e64) : ~e64 {
    x @(-_T)                             ((( Aucun -> Aucun, Attente -> propage )))
}

fonc demo(x: ~e64, r: E!e64) {
    afficher(x @(o_O))                   ((( tri sans consommation )))
    afficher(r @(-_-) @(o_O))            ((( E!e64 -> ~e64 -> tri )))
    afficher(x @(>_<)("valeur absente")) ((( panique avec message littéral )))
    afficher(r @(^_^))                   ((( assertion de succès )))
}
```

### Ombres & Cristaux

Modèle de propriété à trois états qui évite les `.cloner()` routiniers sans GC ni durées de vie `'a` :

- **Dernier souffle** : un `selon` sur une valeur temporaire ou sur la dernière utilisation d'une variable locale transfère la propriété sans copie.
- **Ombres** : une liaison locale `fixe` (alias, `forme`, `Présent`) ancrée sur des parents non mutés reste un emprunt léger — zéro copie, zéro compteur de références, zéro allocation — admise y compris sous `@sans_évasion`.
- **Cristaux** : à une frontière d'évasion, une `Chaîne` bascule en cristal immuable partagé en $O(1)$ (bit de poids fort de `cap`, compteur de références, graphe acyclique). Toute mutation (`pousser`) la dégèle une seule fois en tampon unique. Méthodes d'introspection : `.geler()`, `.est_cristal()`, `.nb_refs()`.
- **`@sans_évasion`** (`E0306` ; `@sans_evasion` → `E0010`) : interdit toute évasion ou cristallisation implicite dans la fonction.

```clair
forme Paire { gauche: Chaîne, droite: Chaîne }

@sans_évasion
fonc longueur_paire(a: Chaîne, b: Chaîne) : n64 {
    fixe p = Paire(gauche: a, droite: b) ((( Ombre : 0 copie, 0 cristal )))
    p.gauche.longueur() + p.droite.longueur()
}

fonc exemple_cristaux(opt: ~Chaîne) : Chaîne {
    fixe s = selon opt { Présent(t) -> t, Attente -> "", Aucun -> "" } ((( Dernier souffle )))
    var copie_mut = s                                                   ((( Cristal partagé O(1) )))
    copie_mut.pousser("!")                                              ((( Dégel unique en tampon propre )))
    copie_mut
}
```

### Contrats de coût

Les attributs se combinent dans n’importe quel ordre. Dans cet exemple, Clair emprunte le tableau, lit ses éléments sans copier le bloc et vérifie un budget de 4 096 octets de pile.

```clair
@sans_évasion
@sans_allocation
@sans_copie
@pile(4 Ko)
fonc somme(t: [e64; 3]) : e64 {
    var s: e64 = 0
    pour i dans 0..3 { s += t[i] }
    s
}

fonc principal() : e64 {
    fixe t: [e64; 3] = [1, 2, 3]
    afficher(somme(t))
    0
}
```

| Attribut | Ce que vérifie le compilateur | Erreur |
| --- | --- | --- |
| `@sans_allocation` | Aucune allocation ou réallocation sur le tas de Clair, même lors de la cristallisation d’une chaîne. Les libérations restent admises. | `E0307` |
| `@sans_copie` | Aucun appel à `.cloner()`, aucun clonage implicite ni aucune copie de bloc effectuée par `__clair_memcpy`. Les lectures, affectations scalaires et transferts de registres restent admis. | `E0308` |
| `@pile(4 Ko)` | La borne calculée pour la chaîne d’appels la plus coûteuse tient dans le budget. Une borne inconnue entraîne aussi un refus. | `E0309` |

`compiler` et `vérifier` suivent les appels directs, y compris ceux vers les fonctions sans annotation et les routines générées. Les deux commandes examinent toutes les branches émises, même si certaines ne sont jamais prises. Les contrats ne génèrent aucun contrôle à l’exécution. Avec un contrat, `vérifier` produit le code en mémoire sans écrire de fichier.

Une fonction exportée par `externe "C" fonc` possède un corps vérifiable. Un appel indirect ou un appel à une fonction C importée empêche de prouver ces contrats. Les ressources internes des primitives système utilisées par le runtime restent hors du calcul.

#### Copies et emprunts

Renvoyer un tableau par valeur peut copier son contenu sans allouer sur le tas. Dans ce cas, `@sans_allocation` peut réussir et `@sans_copie` échouer. Le diagnostic donne le chemin qui mène à la copie.

```text
Erreur [E0308]: @sans_copie : dupliquer -> __clair_memcpy -> copie de bloc
```

La vérification couvre les opérations de copie produites par Clair. Elle ne reconnaît pas une copie réécrite à la main dans une boucle élément par élément. Pour parcourir une liste empruntée, préférer un accès par indice à la création d’un clone.

#### Budget de pile

Le budget est un entier positif suivi de `oct`, `Ko` (1 024 octets) ou `Mo` (1 048 576 octets). Un budget nul, une unité absente ou incompatible et un produit hors de la plage de `n64` déclenchent `E0104`. Un littéral entier trop grand déclenche `E0007`. Répéter un attribut déclenche `E0101`.

La borne inclut le cadre aligné, les registres sauvegardés, les temporaires, les arguments sur la pile et le coût des appels pour la cible sélectionnée. Les appels successifs réutilisent la pile. Les appels imbriqués cumulent leurs cadres. La borne peut surestimer le pic réel, notamment quand une routine du runtime réserve de la place dans plusieurs branches. La récursion directe ou mutuelle reste admise pour les deux autres contrats, mais empêche de prouver un budget de pile.

Pour comparer deux cibles, utiliser le même fichier avec `--cible`.

```sh
./build/s3/clair vérifier tests/e2e/contrats_cout.clr --cible x86_64-linux
./build/s3/clair vérifier tests/e2e/contrats_cout.clr --cible aarch64-macos
```

### UFCS pur & pipelines (`|>`)

- Aucun mot-clé `impl` ni `soi` : toute fonction dont le premier paramètre correspond s'appelle en méthode (`p.aire()`), avec résolution de surcharge par type.
- Enchaînement naturel par `|>` : `3 |> doubler |> ajouter(4) |> afficher`.

### Motifs d'octets dans `selon`

- Filtrage binaire direct sur `Liste[n8]` et `Chaîne` (autres types -> `E0286`).
- Littéraux d'octet/caractère (`<= 255`), préfixes de chaîne (`["HTTP/", maj, '.', min]`), jokers `_`, liaisons `n8` / `e8` / `Grand[T]` / `Petit[T]` (autres types -> `E0285`) avec contrôle de bornes automatique.
- Tranches de queue `..` / `reste..` (copie possédée `Liste[n8]`, zéro fuite sous `--vérifier-mémoire`).

### Unités physiques (`unité`)

- Types dimensionnels sans surcoût à l'exécution : `f64[m]`, `f64[m/s]`, `f64[kg*m/s^2]`, `e64[oct]`, `f64[1/s]`.
- Unités SI et octets intégrées (`m`, `s`, `kg`, `A`, `K`, `mol`, `cd`, `rad`, `oct`, `km`, `cm`, `mm`, `ms`, `min`, `h`, `g`, `N`, `J`, `W`, `Hz`, `Pa`, `Ko`, `Mo`) et déclarations personnalisées ou emoji (`unité paire = 2 m`, `unité 💰` ; `unite` -> `E0010`).
- Algèbre dimensionnelle à la compilation sur `+ - * / == != < <= > >=` (incompatibilité -> `E0280`, unité inconnue -> `E0281`), extraction explicite par `.valeur()`, et affichage formaté dans `afficher(...)` / `écrire(...)`.

### Constantes, statiques et tableaux fixes (`[T; N]`)

- Globales racine `const` et `statique` / `statique mut` stockées en `.data` (initialiseurs constants vérifiés -> `E0292`, mutation d'immuable -> `E0305`).
- Tableaux de taille fixe `[T; N]` (avec constantes `N`), littéraux `[val; N]` (boucle compacte) et `[a, b, c]` sans allocation tas, contrôle de bornes automatique (`index hors limites`), `pour x dans arr`, `.longueur()`, `.est_vide()`, `.comme_ptr()`, `.comme_ptr_mut()`.
- Introspection de layout à la compilation : `taille_de(T)` et `align_de(T)` (`n64`, utilisables dans les `const`).

### FFI C bidirectionnel

- Import C : `externe "C" [depuis "chemin/ou/lib"] { fonc nom(...) : T [comme "sym_c"] }` (variadique `...`, flottants `xmm0..xmm7` / `xmm0..xmm3` sous Win64, liaison `-L` / `-l` / `--bib`).
- Frontière explicite `non_sûr { ... }` (`non_sur` -> `E0010`) et alias `☢️ { ... }`.
- Pointeurs sûrs d'interface sans `*`/`&` : `Adresse`, `Ptr[T]`, `PtrMut[T]`, pointeurs de fonction `externe "C" fonc(...) : ...`, ponts `Chaîne.depuis_cstr`, `.vers_cstr()`, `.comme_ptr()`, `.comme_ptr_mut()`, alignement C naturel des structures.
- Export direct : `externe "C" fonc ... [comme "sym_c"]` vers `.dylib` (`LC_ID_DYLIB`, `LC_DYLD_EXPORTS_TRIE` ULEB128, `LC_CODE_SIGNATURE`), `.so` (`DT_SONAME`, `DT_RUNPATH`, `DT_HASH`) ou `.dll` (Export Directory triée ASCII).

### Cibles natives

- Option `--cible <x86_64-macos|x86_64-linux|aarch64-linux|aarch64-macos|aarch64-android|aarch64-windows|x86_64-freebsd|aarch64-freebsd|x86_64-android|x86_64-netbsd|x86_64-openbsd|x86_64-windows>` (alias `--target`), défaut détecté via `Sys.os()` et `Sys.arch()`. L’architecture vaut `"x86_64"` ou `"aarch64"`.
- **`aarch64-android`** (alias `termux`, `aarch64-linux-android`) et **`x86_64-android`** (alias `x86_64-linux-android`) produisent des exécutables en ligne de commande pour Termux et des bibliothèques `.so` avec Bionic et `/system/bin/linker64`. `Sys.os()` renvoie `"android"`. La création d’APK reste hors du compilateur.
- **`aarch64-windows`** (alias `windows-arm64`) produit des fichiers PE32+ `.exe` et `.dll` pour Windows ARM64 avec UCRT, arguments variadiques en registres entiers et sondage de la pile.
- **`aarch64-linux`** (alias `arm64-linux`) produit des exécutables PIE et des bibliothèques `.so` pour glibc, avec `/lib/ld-linux-aarch64.so.1` et `R_AARCH64_GLOB_DAT`.
- **`aarch64-macos`** (alias `arm64-macos`) produit des exécutables et des `.dylib` signés pour Apple Silicon, avec pages de 16 Kio et arguments variadiques sur la pile.
- **`x86_64-macos`** : Mach-O `MH_EXECUTE` / `MH_DYLIB`, `LC_DYLD_CHAINED_FIXUPS`, signature ad-hoc SHA-256.
- **`x86_64-linux`** : ELF64 PIE (`ET_DYN`, `PT_INTERP` `/lib64/ld-linux-x86-64.so.2`, `_start` -> `__libc_start_main`, flags `open` `0x241`) et `.so`, segments `PT_LOAD` W^X, symboles C sans préfixe `_`, résolution `libc.so.6` / `libm.so.6` / `libdl.so.2` / `libpthread.so.0` / `libz.so.1`.
- **`x86_64-netbsd`** cible NetBSD 10 avec `/libexec/ld.elf_so`, `libc.so.12`, la note `.note.netbsd.ident` et les arguments de `ps_strings`.
- **`x86_64-openbsd`** utilise `/usr/libexec/ld.so`, `.note.openbsd.ident` et `_csu_finish`. Cette cible expérimentale requiert une version compatible avec `libc.so.104.0`.
- **`x86_64-freebsd`** et **`aarch64-freebsd`** : ELF64 PIE (`EI_OSABI=9`, `PT_INTERP` `/libexec/ld-elf.so.1`, `PT_NOTE` `.note.tag` `NT_FREEBSD_ABI_TAG = 1400000`, `_start` initialisant `*environ`) et `.so`, résolution `libc.so.7` / `libm.so.5` / `libthr.so.3` / `libz.so.6`.
- **`x86_64-windows`** : PE32+ `.exe` (`ImageBase = 0x140000000`, `_mainCRTStartup` -> `__getmainargs`) et `.dll` (`ImageBase = 0x180000000`, `_DllMainCRTStartup`, table d'exports triée), ABI Win64 aux frontières C/OS (`RCX/RDX/R8/R9` + `XMM0..3`, shadow space de 32 octets, préservation `RDI`/`RSI`, `__clair_chkstk`), modes `_O_BINARY`, résolution `msvcrt.dll` / `kernel32.dll` / `advapi32.dll` / `user32.dll` / `ntdll.dll` / `ws2_32.dll` / `zlib1.dll`.

## Architecture & Bootstrap

```text
source.clr
  └─ lexer.clr      (UTF-8, diacritiques, emoji, ((( ... ))), visages @(x_y))
  └─ parser.clr     (AST Clair, unité, motifs d'octets, |>, visages, imports {os})
  └─ contrats.clr   (contrats de coût, parcours des appels après génération)
  └─ analyse.clr    (types statiques, libre, ombres & cristaux, dimensions, FFI)
  └─ codegen.clr    (IR implicite, RAII/drop/clone, ABI SysV & Win64, runtime.clr)
  └─ x86_64.clr     (registres logiques, branchements et encodage x86_64)
  └─ aarch64.clr    (instructions A64, registres, pile, ADRP et relocalisations)
  └─ macho.clr | elf.clr | pe.clr   (binaire final natif, sans linker externe)
```

Dossiers du dépôt :

- `clair` — amorce bootstrap Mach-O x86_64 suivie par Git ; `build/s3/clair` est le compilateur reconstruit à partir des sources actuelles.
- `Makefile` — raccourcis `make test`, `make bootstrap`, `make cross`, `make clean`.
- `.gitignore` — ignore les artefacts temporaires (`build/`, `.DS_Store`, binaires de sortie).
- `.gitattributes` — fins de ligne LF, classification `linguist-language=Clair` et binaires.
- `assets/logo.svg` — logo vectoriel pur (triade inclinée).
- `src/` — sources du compilateur en Clair (`commun`, `lexer`, `ast`, `parser`, `analyse`, `contrats`, `codegen`, `runtime`, `x86_64`, `aarch64`, `macho`, `elf`, `pe`, `sha256`, `principal`).
- `std/` — bibliothèque standard modulaire avec `std/interne/` et `std/os/{macos,linux,android,freebsd,netbsd,openbsd,windows}/`.
- `examples/` — `calculatrice.clr`.
- `tests/` — suite autonome sans dépendance externe.

Reproduire le point fixe courant (3 étapes) via `make bootstrap` — sans modifier l’amorce suivie —, ou manuellement (sur macOS x86_64 avec l’amorce du dépôt) :

```sh
mkdir -p build/s1 build/s2 build/s3
./clair compiler src/principal.clr -o build/s1/clair
./build/s1/clair compiler src/principal.clr -o build/s2/clair
./build/s2/clair compiler src/principal.clr -o build/s3/clair
cmp build/s2/clair build/s3/clair
shasum -a 256 build/s1/clair build/s2/clair build/s3/clair
```

> Le nom de sortie `clair` doit rester identique dans chaque répertoire : l'identifiant Mach-O intégré dépend du nom de base du fichier.

SHA-256 de l’amorce suivie par Git (`./clair`), vérifié en CI :

```text
4d005d5473eb0aceac3e4328799cf1c1b3dd09efb85a6df68a7169eaf0d4c9c0
```

## Suite de tests

```sh
# Construit ou actualise build/s3/clair, puis teste les sources actuelles :
make test
# Sur Linux ou une autre architecture, à partir d’une amorce native compatible :
make test BOOTSTRAP=/chemin/vers/clair
# Pour tester explicitement un compilateur déjà reconstruit :
make test CLAIR=/chemin/vers/clair
# Script autonome après make bootstrap :
./tests/run.sh
```

La suite complète s’exécute nativement sur macOS et Linux (avec Python 3 et zlib). Les tests FFI utilisent des bibliothèques natives. Les empreintes SHA-256 des signatures Mach-O AArch64 croisées sont contrôlées sur les deux systèmes ; les validations supplémentaires par `codesign` ne sont effectuées que sur macOS.

| Suite | Cas | Couverture |
| --- | ---: | --- |
| `compile-fail` | 175 | Diagnostics `E0001`–`E0312` (`E0010` incl. `sédénion`/`appel_système`, `E0110`, `E0220`, `E0230` incl. `belnap`, `E0260`–`E0266`, `E0270`–`E0277`, `E0280`–`E0281`, `E0285`–`E0286`, `E0290`–`E0292`, `E0306`–`E0312`) |
| `diagnostics` | 1 | Emplacements Unicode, imports imbriqués et génériques |
| `facettes` | 1 | 41 cas de visibilité, identités, génériques, diagnostics et compilation croisée sur 12 cibles |
| `contrats` | 1 | Vérification et compilation sur 12 cibles (incl. `visages`), exports C, allocations, copies et budgets de pile à l’octet près |
| `e2e` | 51 | Exécution avec `--vérifier-mémoire` (`libre`, UFCS/`|>`, motifs d'octets, `unité`, `belnap`, `flou`, tour Cayley–Dickson 2D→64D incl. `trigintaduonion`/`sexagintaquatornion`/`.paire`, ombres & cristaux sous `@sans_évasion`, `visages`, `const`/`statique`/`[T; N]`/`uname`, `Sys.os()`/`Sys.arch()`, `std` incl. chemins POSIX & Windows, `motif`/DSL/`glob`, `encodage`/`date`/`cli`/`csv`/`toml`, `aleatoire`/`fichier`/`dossier` v2/`processus`/`reseau`/`http` durci, `maths` pur sans `libm`, `crypto` RFC + `table` SipHash-2-4, fuzzing des parseurs, JSON/zlib, FFI) |
| `paniques` | 14 | Débordement, division par zéro, hors limites (listes et `[T; N]`), conversions invalides sur `libre`, paniques de `visages` |
| `v02` | 1 | Multi-fichiers (`importer`, `Fichier`, `Sys`, arguments CLI) |
| `calculatrice` | 1 | `examples/calculatrice.clr` |
| `exécutable natif` | 1 | Exécution, validation `codesign --verify` sur macOS |
| `ffi bidirectionnel` | 1 | `MH_DYLIB` signée sur macOS ou `.so` Linux, liaison `-L`/`-l`, `dlopen`/`dlsym` |
| `cible Linux x86_64` | 1 | ELF64 PIE, `.so`, `DT_HASH`, `DT_RELA`, `DT_SONAME`, `DT_RUNPATH`, `.data`, auto-hébergement croisé |
| `AArch64 Linux, macOS, Android, FreeBSD et Windows + x86_64 Android, NetBSD et OpenBSD` | 8 | Exécutables, bibliothèques, imports, relocalisations ELF, signatures Mach-O et imports UCRT |
| `cible FreeBSD x86_64` | 1 | ELF64 FreeBSD (`EI_OSABI=9`, `PT_NOTE`, `/libexec/ld-elf.so.1`, `libc.so.7`, `environ`), `.so`, auto-hébergement croisé |
| `cible Windows x86_64` | 1 | PE32+ `.exe`/`.dll`, IDT/ILT/IAT, Export Directory triée, Win64 ABI, auto-hébergement croisé |
| `std` | 1 | Imports, fichiers binaires, flux, variables absentes et vides (4 cibles) |
| `std complet` | 1 | `std/std.clr` complet + `std/donnees/zlib.clr` (macOS + Linux + FreeBSD + Windows) |
| `auto-hébergement` | 1 | Bootstrap `clair -> clair2 -> clair3` avec `clair2 == clair3` |
| **Total** | **261** | 261 cas de la suite (dont les groupes diagnostics et facettes) |

### Fuzzing et CI

- **Fuzzer des parseurs (`make fuzz`)** : exécute `tests/fuzz.clr` compilé avec `--vérifier-mémoire` (`FUZZ_ITERS=5000` par défaut, graine CSPRNG ou explicite en second argument) sur les 7 parseurs (`json`, `toml`, `csv`, `encodage`/`url`, `date`, `motif`/`motif_lisible`/`glob`, `http`). Une version déterministe (`tests/e2e/std_fuzz_parseurs.clr`) est intégrée directement à `make test`, et les parseurs récursifs bornent leur profondeur (`JSON: 128`, `TOML: 64`, `Motif: 64`).
- **CI multi-OS (`.github/workflows/ci.yml`)** :
  - `macos-15-intel` : hygiène (`std/` sans bannières, SHA-256 amorce), bootstrap natif `s2 == s3`, `make test` et `make fuzz` avec le compilateur reconstruit et compilation croisée des binaires Linux/ARM64/Windows.
  - `ubuntu-latest` (`x86_64-linux`) : bootstrap natif `s2 == s3`, contrôle d'absence de `libm`, tests e2e (incl. syscalls Linux et boucle TCP réelle), diagnostics, facettes et fuzzing natif.
  - `macos-15` (`aarch64-macos`) : bootstrap natif `s2 == s3`, `codesign --verify --strict`, tests e2e, diagnostics, facettes et fuzzing natif.
  - `windows-latest` (`x86_64-windows`) : bootstrap natif PE32+ `s2 == s3`, tests e2e portables et fuzzing natif.
  - Campagne de fuzzing prolongée (`FUZZ_ITERS=25000`) chaque lundi (`schedule`).

## Feuille de route

- Exécuter la suite sur matériel AArch64 Linux et Apple Silicon.
- Lecture par blocs avec limite de taille, écriture atomique et pré-allocation `Liste.réserver`.
- Exécution des binaires `x86_64-windows` et `x86_64-freebsd` en CI / émulation.

## Licence

Distribué sous licence [Apache-2.0](LICENSE).
