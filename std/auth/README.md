# Authentification : modules explicites

Ces interfaces C sont à importer à la demande. Aucune politique de connexion
ou d'autorisation n'est fournie. Les programmes qui n'importent pas ces
modules n'acquièrent pas de dépendance PAM ou libxcrypt.

| Import | Cible et rôle |
| --- | --- |
| `std/auth/pam_linux.clr` | Linux-PAM LP64 (`libpam.so.0`), transactions, conversations, compte, credentials, session, items et environnement. |
| `std/auth/shadow_linux.clr` | glibc LP64, enregistrements `spwd` et lectures réentrantes. |
| `std/auth/xcrypt_linux.clr` | libxcrypt (`libcrypt.so.1`), `crypt_ra` réentrant, sans supposer la taille de `struct crypt_data`. |
| `std/auth/bsd_openbsd.clr` | Déclaration de `auth_userokay` conforme à [bsd_auth.h](https://github.com/openbsd/src/blob/master/include/bsd_auth.h). Import ELF x86_64 vérifié par compilation croisée uniquement. |

**Conversation PAM.** Conserver un `PamDialogue` à une adresse stable pendant
toute la transaction. Dans `PamConversation`, mettre `dialogue: pam_dialoguer`
et `contexte: PtrMut.depuis(mut donnees).comme_adresse()`. Le callback
`traiter(style, message, sortie, contexte)` appartient à l'application : il
choisit les E/S ou refuse une demande de saisie non interactive. Les messages
sont empruntés pour la durée de l'appel. Les notifications ne produisent pas de
réponse. Pour une saisie, transférer dans la sortie une chaîne C terminée par
zéro, allouée avec l'allocateur C (p. ex. `pam_dupliquer_reponse`).
Ne **jamais** y écrire le pointeur d'une liste Clair, d'une constante ou d'une
variable locale. En cas d'échec partiel, l'adaptateur efface et libère les
réponses déjà transférées; sur succès, elles appartiennent à PAM. Le nettoyage
du tampon de saisie initial reste à la charge de l'application.

**Transaction.** Tester chaque résultat de PAM; seul `PAM_SUCCES` indique le
succès. Une authentification réussie ne remplace pas le contrôle de compte.
Après un `pam_commencer` réussi, terminer la transaction exactement une fois
avec le dernier statut. Ne plus utiliser le handle, les items ou les valeurs
d'environnement empruntées après `pam_terminer`. Les résultats de
`pam_liste_env` sont au contraire des copies possédées : libérer la liste et
ses chaînes avec `pam_liberer_liste_env`.

**Shadow et libxcrypt.** Le tampon de `shadow_lire_nom` appartient à
l'appelant. Contrôler d'abord le code de retour puis le pointeur résultat;
les champs de l'entrée sont empruntés à ce tampon. `xcrypt_calculer` est
l'interface `crypt_ra` de libxcrypt, pas un moteur yescrypt embarqué. Fournir
une zone nulle et une taille nulle au premier appel, puis les mêmes variables
pour la réutilisation ou `xcrypt_liberer`. Le résultat est emprunté à la
zone. Ne pas authentifier sur erreur, compte verrouillé, expiration ou
algorithme absent. Pas de promesse de compatibilité musl/OpenPAM, ni de
repli sur un algorithme différent.

**Tests sans privilèges.** Sur Linux x86_64/glibc avec un compilateur C,
Linux-PAM >= 1.4 et libxcrypt :

```sh
CLAIR=/chemin/vers/clair tests/auth/run.sh
```

Le test C vérifie le dialogue à plusieurs messages (dont erreurs et réponses
partielles) et libère avec `free` les réponses reçues de Clair. Le test
transactionnel utilise un répertoire PAM temporaire vide, ne demande aucune
authentification et n'ouvre aucune session. Le parseur shadow reçoit une ligne
synthétique; aucun test n'appelle `getspnam_r` sur un compte du système.
`AUTH_YESCRYPT=1` exige également le vecteur yescrypt du fournisseur local.
`AUTH_ASAN=1` active AddressSanitizer sur le banc C si disponible.

Références ABI : [Linux-PAM](https://github.com/linux-pam/linux-pam/tree/master/libpam/include/security),
[libxcrypt](https://github.com/besser82/libxcrypt). Le comportement OpenPAM
(macOS/FreeBSD), les comptes réels et les déploiements privilégiés ne sont
pas testés par ces cas.
