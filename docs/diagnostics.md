# Emplacements des diagnostics

Les erreurs du compilateur conservent le format stable `Erreur [E…]: …`.
Lorsqu'une erreur est associée à du code source, la ligne suivante donne
le fichier, la ligne et la colonne (à partir de 1), suivis de l'extrait et
d'un repère :

    Erreur [E0204]: type inconnu 'Fantome'
      --> module.clr:2:18
       |     fixe numéro: Fantome = 0
       |                  ^

Le lexer conserve les décalages en octets UTF-8 ; les colonnes affichées
comptent les points de code Unicode, pas les octets ni les cellules
graphiques du terminal. Les tabulations sont conservées dans le repère.
Le parseur fournit une origine aux expressions, types, instructions et
déclarations. La monomorphisation préserve ces origines, y compris dans
les fonctions génériques provenant d'un autre fichier. Une erreur lors
de l'ouverture d'un module importé indique la directive qui a demandé
cet import. Un diagnostic peut être associé à l'expression ou à la
déclaration qui l'englobe quand aucune position plus précise n'existe.

Les erreurs sans nœud source (fichier d'entrée absent, point d'entrée
manquant, E/S de sortie, erreurs de l'éditeur de liens sur des symboles
synthétiques) n'inventent pas de position. Les paniques du programme
exécuté ne sont pas des diagnostics de compilation.

Vérification :

    python3 tests/diagnostics.py /chemin/vers/clair
