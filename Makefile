.PHONY: all bootstrap test fuzz cross clean

CLAIR ?= ./clair
FUZZ_ITERS ?= 5000

all: test

bootstrap:
	@mkdir -p build/s1 build/s2 build/s3
	$(CLAIR) compiler src/principal.clr -o build/s1/clair
	./build/s1/clair compiler src/principal.clr -o build/s2/clair
	./build/s2/clair compiler src/principal.clr -o build/s3/clair
	cmp -s build/s2/clair build/s3/clair
	rm -f ./clair
	mv build/s2/clair ./clair
	rm -rf build
	shasum -a 256 ./clair

test:
	CLAIR="$(CLAIR)" ./tests/run.sh

fuzz:
	@mkdir -p build
	$(CLAIR) compiler tests/fuzz.clr -o build/fuzz --vérifier-mémoire
	./build/fuzz $(FUZZ_ITERS)

cross:
	@mkdir -p build
	$(CLAIR) compiler src/principal.clr -o build/clair-aarch64-freebsd --cible aarch64-freebsd
	$(CLAIR) compiler src/principal.clr -o build/clair-x86_64-android --cible x86_64-android
	$(CLAIR) compiler src/principal.clr -o build/clair-x86_64-netbsd --cible x86_64-netbsd
	$(CLAIR) compiler src/principal.clr -o build/clair-x86_64-openbsd --cible x86_64-openbsd
	$(CLAIR) compiler src/principal.clr -o build/clair-aarch64-android --cible aarch64-android
	$(CLAIR) compiler src/principal.clr -o build/clair-aarch64-windows.exe --cible aarch64-windows
	$(CLAIR) compiler src/principal.clr -o build/clair-aarch64-linux --cible aarch64-linux
	$(CLAIR) compiler src/principal.clr -o build/clair-aarch64-macos --cible aarch64-macos
	$(CLAIR) compiler src/principal.clr -o build/clair-linux --cible x86_64-linux
	$(CLAIR) compiler src/principal.clr -o build/clair-freebsd --cible x86_64-freebsd
	$(CLAIR) compiler src/principal.clr -o build/clair-windows.exe --cible x86_64-windows

clean:
	rm -rf build
	find . -name ".DS_Store" -delete
