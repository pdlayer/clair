#!/bin/sh
# Linux/glibc LP64. Set CLAIR to the native Clair compiler.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root"
clair=${CLAIR:-./clair}
cc=${CC:-cc}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -m 700 "$tmp/conf"
# Do not read system PAM service policy or perform authentication/session calls.
printf '# private empty service\n' > "$tmp/conf/clair-test"
printf '# private empty fallback\n' > "$tmp/conf/other"
"$clair" compiler std/auth/pam_linux.clr --std std --so --soname libclair-testpam.so -o "$tmp/libclair-testpam.so"
if [ "${AUTH_ASAN:-0}" = 1 ]; then
    "$cc" -fsanitize=address -Wall -Wextra -Werror tests/auth/pam_fixture.c "$tmp/libclair-testpam.so" -Wl,-rpath,"$tmp" -o "$tmp/callback"
else
    "$cc" -Wall -Wextra -Werror tests/auth/pam_fixture.c "$tmp/libclair-testpam.so" -Wl,-rpath,"$tmp" -o "$tmp/callback"
fi
"$tmp/callback"
"$clair" compiler tests/auth/transaction.clr --std std -o "$tmp/transaction"
"$tmp/transaction" "$tmp/conf"
"$clair" compiler tests/auth/shadow_xcrypt.clr --std std -o "$tmp/shadow"
"$tmp/shadow"
if [ "${AUTH_YESCRYPT:-0}" = 1 ]; then "$tmp/shadow" yescrypt; fi
printf 'auth: tests OK\n'
