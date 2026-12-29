# Durcissement des binaires ELF

L'émetteur sépare les segments R, RX et RW ; la pile ELF est non exécutable.
Les exécutables sont des PIE. Les exécutables et les bibliothèques partagées
demandent la résolution immédiate des imports (BIND_NOW). Le segment
`PT_GNU_RELRO` englobe toute la GOT et `.dynamic` : après résolution, un
chargeur compatible les rend non modifiables. Les variables globales de
`.data` restent sur des pages distinctes, accessibles en écriture.

Sur **x86_64-linux / glibc**, chaque corps de fonction compilé depuis Clair,
y compris les définitions `externe "C"`, sauvegarde le garde TLS du chargeur
après avoir copié ses paramètres. Chaque retour normal, anticipé ou d'erreur
le vérifie. Un écart termine le processus par `exit_group(127)`, sans exécuter
les callbacks de fin de programme. Le garde utilise un emplacement temporaire
d'arguments qui n'est plus vivant : les bornes `@pile` ne changent pas.

Ces canaris ne sont pas émis pour les autres ABI ; ils ne couvrent pas le
runtime en assembleur ni les helpers synthétiques de copie/destruction.
Le générateur Linux utilise le **chargeur glibc** : il ne s'agit pas d'une
prise en charge de musl ni d'une édition de liens statique. Un nom de
chargeur différent ne suffirait pas à prendre en charge ces configurations.
Ces protections ne constituent pas un audit de sécurité d'un programme setuid.

**Vérification** (après reconstruction du compilateur) :

    python3 tests/hardening/check.py /chemin/vers/clair

Le test contrôle les en-têtes d'un PIE et d'une bibliothèque pour les huit
cibles ELF, une GOT de plusieurs pages et les gardes des fonctions Clair et C.
Sur Linux x86_64 avec le chargeur glibc, il exécute aussi le témoin et
vérifie les droits réels des pages après chargement de la bibliothèque
(`/proc/self/maps`), ainsi que le refus d'un canari invalide.
