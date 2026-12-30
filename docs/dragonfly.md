# DragonFly BSD x86-64 (expérimental)

`x86_64-dragonfly` produit des exécutables PIE et des bibliothèques ELF64.
`Sys.os()` et l’import `{os}` utilisent `dragonfly`, et non `freebsd`.
Ce n’est pas une cible ARM64.

## Ce que la CI vérifie

Depuis la racine, après `make bootstrap` sur un hôte pris en charge :

```sh
mkdir -p build/dragonfly
python3 tests/targets.py ./build/s3/clair build/dragonfly x86_64-dragonfly
./build/s3/clair compiler src/principal.clr --cible x86_64-dragonfly -o build/dragonfly/clair
readelf -W -l -n -d build/dragonfly/clair
```

Les fixtures contrôlent les en-têtes ELF, les notes, les dépendances de
la bibliothèque standard, les relocalisations et l’absence de `PT_INTERP`
sur les bibliothèques partagées. Un bootstrap croisé produit un compilateur
DragonFly ; l’exécuter sous Linux ne constituerait pas un test de la cible.
La CI habituelle n’a pas de runner DragonFly.

## Test sur une machine ou VM DragonFly

Copier `build/dragonfly/clair` et le dépôt correspondant sur la machine
x86-64 DragonFly 6.4. Depuis la racine du dépôt, avec le compilateur copié
dans `./clair-dragonfly` :

```sh
chmod +x ./clair-dragonfly
mkdir -p build/dragonfly-native
./clair-dragonfly compiler tests/e2e/v2_sys_os.clr --std std -o build/dragonfly-native/sys
./build/dragonfly-native/sys
CLAIR="$PWD/clair-dragonfly" sh tests/bsd/io.sh
CLAIR="$PWD/clair-dragonfly" sh tests/dragonfly_posix/native.sh
cc -std=gnu11 -Wall -Wextra -Werror tests/dragonfly_std/abi.c -o build/dragonfly-native/abi
./build/dragonfly-native/abi
./clair-dragonfly compiler tests/dragonfly_std/systeme.clr --std std --vérifier-mémoire -o build/dragonfly-native/systeme
./build/dragonfly-native/systeme
./clair-dragonfly compiler src/principal.clr -o build/dragonfly-native/s1
./build/dragonfly-native/s1 compiler src/principal.clr -o build/dragonfly-native/s2
./build/dragonfly-native/s2 compiler src/principal.clr -o build/dragonfly-native/s3
cmp build/dragonfly-native/s2 build/dragonfly-native/s3
```

La sortie de `sys` doit être `dragonfly` puis `x86_64`. Le test I/O
exerce réellement un pipe et `poll`; le bootstrap compare ses deux derniers
étages. Ces commandes sont des vérifications à réaliser sur le système
cible, pas des garanties apportées par l’inspection de l’ELF.

## Sources de l’ABI

- [Entrée ELF du noyau](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/sys/cpu/x86_64/misc/elf_machdep.c) : `ELFOSABI_NONE`, interpréteur `/libexec/ld-elf.so.2`.
- [Marquage du CRT](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/csu/common/notes.h), [structure de la note](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/csu/common/crtbrand.c) et [version de l’ABI](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/sys/sys/param.h).
- [Démarrage x86-64](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/csu/x86_64/crt1.c) : arguments et environnement, initialisation TLS et initialisateurs du chargeur.
- [Version de libc](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/libc/Makefile), [version par défaut des bibliothèques système](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/Makefile.inc) applicable à [libz](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_4/lib/libz/Makefile).
