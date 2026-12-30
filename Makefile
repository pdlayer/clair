.PHONY: all bootstrap test fuzz cross clean

# Le binaire suivi par Git est une amorce, pas nécessairement le compilateur
# à jour. Sans CLAIR explicite, les commandes utilisent le point fixe local.
ifeq ($(origin CLAIR), undefined)
CLAIR := ./build/s3/clair
BOOTSTRAP ?= ./clair
COMPILER_DEP := build/s3/clair
else
BOOTSTRAP ?= $(CLAIR)
COMPILER_DEP :=
endif
FUZZ_ITERS ?= 5000
SOURCES := $(shell find src -type f -name '*.clr')

.DELETE_ON_ERROR:

all: test

bootstrap: build/s3/clair

build/s3/clair: $(BOOTSTRAP) $(SOURCES) Makefile
	@mkdir -p build/s1 build/s2 build/s3
	"$(BOOTSTRAP)" compiler src/principal.clr -o build/s1/clair
	./build/s1/clair compiler src/principal.clr -o build/s2/clair
	./build/s2/clair compiler src/principal.clr -o build/s3/clair
	cmp -s build/s2/clair build/s3/clair
	shasum -a 256 build/s2/clair build/s3/clair

test: $(COMPILER_DEP)
	CLAIR="$(CLAIR)" ./tests/run.sh

fuzz: $(COMPILER_DEP)
	@mkdir -p build
	"$(CLAIR)" compiler tests/fuzz.clr --std std -o build/fuzz --vérifier-mémoire
	./build/fuzz $(FUZZ_ITERS)

cross: $(COMPILER_DEP)
	@mkdir -p build
	"$(CLAIR)" compiler src/principal.clr -o build/clair-aarch64-freebsd --cible aarch64-freebsd
	"$(CLAIR)" compiler src/principal.clr -o build/clair-x86_64-android --cible x86_64-android
	"$(CLAIR)" compiler src/principal.clr -o build/clair-x86_64-netbsd --cible x86_64-netbsd
	"$(CLAIR)" compiler src/principal.clr -o build/clair-x86_64-openbsd --cible x86_64-openbsd
	"$(CLAIR)" compiler src/principal.clr -o build/clair-x86_64-dragonfly --cible x86_64-dragonfly
	"$(CLAIR)" compiler src/principal.clr -o build/clair-aarch64-android --cible aarch64-android
	"$(CLAIR)" compiler src/principal.clr -o build/clair-aarch64-windows.exe --cible aarch64-windows
	"$(CLAIR)" compiler src/principal.clr -o build/clair-aarch64-linux --cible aarch64-linux
	"$(CLAIR)" compiler src/principal.clr -o build/clair-aarch64-macos --cible aarch64-macos
	"$(CLAIR)" compiler src/principal.clr -o build/clair-x86_64-macos --cible x86_64-macos
	"$(CLAIR)" compiler src/principal.clr -o build/clair-linux --cible x86_64-linux
	"$(CLAIR)" compiler src/principal.clr -o build/clair-freebsd --cible x86_64-freebsd
	"$(CLAIR)" compiler src/principal.clr -o build/clair-windows.exe --cible x86_64-windows

clean:
	rm -rf build
	find . -name ".DS_Store" -delete
