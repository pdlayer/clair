# Lire une chaîne comme de l'UTF-8

`importer "std/texte/unicode.clr"` (ou `"std/unicode.clr"`). Les méthodes
habituelles `longueur()`, `octet(i)` et `tranche(a, b)` restent en **octets**.

```clair
fonc recopier_utf8(s: Chaîne) : ErreurUnicode!Chaîne {
    var pos: n64 = 0
    var copie = Chaîne.nouvelle()
    tant pos < s.longueur() {
        fixe cp = essayer utf8_suivant(s, mut pos)
        essayer utf8_ajouter(mut copie, cp)
    }
    copie
}
```

- `utf8_suivant` lit un scalaire (`n32`) et avance le curseur de 1 à 4 octets.
  Partir sur un octet de continuation échoue avec `SéquenceInvalide`; partir à la
  fin ou au-delà échoue avec `IndiceHorsLimites`. Un échec ne déplace pas le curseur.
- `utf8_ajouter` ajoute ce scalaire sans toucher au reste de la chaîne. Une valeur
  entre U+D800 et U+DFFF ou supérieure à U+10FFFF donne `ScalaireInvalide` sans ajout.
- `utf8_valide(s)` vérifie l'intégralité de la chaîne. `utf8_première_erreur(s)`
  indique l'indice du **premier octet de la séquence** défectueuse, pas nécessairement
  de l'octet de continuation fautif. `Aucun` signifie que tout est valide.
- `utf8_longueur(s)` compte les scalaires ; `utf8_tranche(s, début, fin)`
  extrait les scalaires de `début` inclus à `fin` exclu. Ces opérations refusent
  les chaînes mal formées ; les indices ne sont pas ramenés dans les bornes.

Le module ne normalise rien. Un `é` précomposé compte pour un scalaire, un
`e` suivi d'un accent combinant pour deux. NUL et U+FEFF sont des scalaires
ordinaires ; aucune marque d'ordre des octets n'est supprimée. Le module
ne segmente pas les graphèmes et n'utilise ni table Unicode ni bibliothèque système.
