# SHA-256 incrémental et effacement des octets

Les fonctions historiques `sha256`, `sha256_hex` et `sha256_texte` gardent leur signature. Pour travailler par fragments, importer `std/crypto.clr` :

```clair
var ctx = sha256_nouveau()
sha256_ajouter_texte(mut ctx, "a")
fixe suite: Liste[n8] = [98, 99]
sha256_ajouter(mut ctx, suite)
fixe digest = sha256_finir(ctx)
afficher(sha256_vers_hex(digest))
```

L'état n'accumule pas les fragments. Il contient les huit mots d'état, un bloc de 64 octets et deux compteurs. La finalisation travaille sur une copie de taille fixe : elle peut être répétée, et l'original peut continuer à recevoir des octets. La longueur totale représentable par SHA-256 est de 2^61 − 1 octets.

Pour un tampon de lecture réutilisé, passer seulement la partie effectivement lue à `sha256_ajouter_prefixe(mut ctx, tampon, n)`. La fonction renvoie `ErreurCrypto.ParametreInvalide` si le préfixe dépasse le tampon ou si la longueur totale dépasse la limite de SHA-256. Une erreur ne modifie pas l'état. Ne jamais convertir un code de lecture négatif en longueur non signée.

Le module optionnel `std/crypto_fichier.clr` offre `sha256_fichier(chemin) : ErreurFichier![n8; 32]`. Il lit par blocs de 4 Kio sans seek, propage les erreurs d'ouverture, lecture et fermeture et ne stocke pas le fichier entier. Son résultat porte sur les octets lus : un chemin rouvert ultérieurement peut désigner un autre fichier. Si l'identité du fichier a un rôle de sécurité, l'appelant doit conserver le descripteur vérifié et utiliser la version par fragments.

## Ce que garantit l'effacement

`effacer_octets(mut secret)` écrit des zéros en place sur les `secret.longueur()` octets accessibles d'une `Liste[n8]`, sans modifier sa longueur. Une liste vide est acceptée. Faire l'appel **avant** de raccourcir ou de libérer la liste, y compris sur les chemins d'erreur.

- Linux, FreeBSD et OpenBSD : appel libc à `explicit_bzero` ; NetBSD : `explicit_memset` ; macOS : `memset_s`. La bibliothèque système de la cible doit fournir ce symbole.
- Android et Windows : appel externe à `memset` par la table d'imports du backend natif actuel. Il n'y a pas de garantie de non-élimination de C `memset` en général : ne pas transposer cette propriété à un autre backend, une traduction en C ou une construction LTO sans la revérifier.

Aucune de ces primitives ne peut effacer des copies créées antérieurement, les octets hors de la longueur logique, des registres, des pages de swap ou des dumps. Ne pas utiliser une `Chaîne` immuable ou partagée comme conteneur de mot de passe en supposant qu'une copie en liste permet d'effacer l'original.
