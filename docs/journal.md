# Journal et terminal

`importer "std/journal.clr"` (chemin canonique : `std/systeme/journal.clr`).
Le journal n'a ni seuil global, ni horloge implicite, ni dépendance à un démon.

```clair
fixe champs: Liste[ChampJournal] = [ChampJournal(clé: "port", valeur: "8080")]
fixe état = journal_écrire(CanalJournal.Diagnostic, NiveauJournal.Info,
                           NiveauJournal.Avertissement, "port occupé", champs)
```

Ici, stderr reçoit `WARN "port occupé" "port"="8080"` suivi d'un LF.
`Sortie` sélectionne stdout. Le seuil est inclusif : Débogage < Info <
Avertissement < Erreur. `journal_actif(seuil, niveau)` permet d'éviter la
construction d'un message coûteux. `journal_écrire` renvoie `Filtré` sans E/S,
`Écrit` après écriture de la ligne entière, ou `Incomplet` si la sortie n'a pas
accepté tous les octets. Une écriture partielle peut déjà être visible. Ce
n'est pas une écriture atomique entre producteurs ; sur POSIX, la politique
habituelle de SIGPIPE du processus reste applicable.

Pour une autre destination, `journal_formater(niveau, message, champs)` fournit
le même texte sans délimiteur final. Chaque clé, valeur et message est cité :
`"` et `\` sont échappés avec une barre oblique inverse ; tout octet hors de
l'intervalle ASCII imprimable 32–126 est encodé en `\xHH`. Cela inclut
les accents UTF-8, les octets invalides, les retours à la ligne, NUL et ESC.
Le format est réversible par octets (ce n'est pas du JSON) et conserve l'ordre
des champs, même si une clé se répète. L'échappement ne masque pas les secrets.

## Syslog (Linux uniquement)

`importer "std/posix/syslog.clr"` ajoute `journal_syslog(seuil, niveau, message,
champs)`. Le module normal n'importe pas syslog ; l'import explicite échoue
à la compilation pour une cible non prise en charge. Le récepteur appelle
`syslog(LOG_USER | priorité, "%s", ligne)` selon l'ABI de `<syslog.h>`,
sans changer l'identité ni le masque du processus. Les quatre niveaux correspondent
à LOG_DEBUG, LOG_INFO, LOG_WARNING et LOG_ERR. `ÉtatSyslog.Filtré` signifie
qu'aucun appel n'a eu lieu ; `Soumis` ne confirme **pas** la livraison puisque
syslog(3) ne renvoie pas de statut.

## Terminal

Avec `std/terminal.clr`, `écrire_stderr(octets)` renvoie le nombre d'octets
écrits, comme `écrire_stdout`. `avec_mode_brut(fd, rappel)` est la version à
portée délimitée des fonctions existantes : elle appelle le rappel seulement
après activation et restaure l'état d'origine au retour normal. Ce mode
interactif existant n'est pas un équivalent complet de cfmakeraw(3).
`ErreurModeBrut.Activation` et `Restauration` distinguent les échecs.
Pas de protection en cas d'abandon du processus, de signal fatal, ou de
fermeture/réutilisation du descripteur par le rappel. Sous Windows, seuls
0 (entrée), 1 (sortie), 2 (erreurs) désignent les flux standard ; utiliser
0 pour le mode de saisie de la console.

Le test portable est `tests/e2e/std_journal.clr`. Sur Linux, exécuter aussi
`python3 tests/std/journal/verifier.py /chemin/vers/clair` pour vérifier un
pseudo-terminal, stderr et l'ABI syslog via un récepteur simulé, sans démon.
