# DragonFly BSD amd64

This backend only targets the native 64-bit little-endian DragonFly ABI. Its
C calling convention is shared with other amd64 systems; the data layouts are
not interchangeable with FreeBSD. In particular:

* Directory entries store the first byte of the name at offset **16**. The
  five fields of `utsname` are **32 bytes** each; a hostname is not the
  same thing as the kernel release.
* `statvfs` writes a **160-byte** object, aligned to 8. Block and fragment
  sizes are at 0 and 8; the block count is at 16 and unprivileged available
  blocks at 32. Byte counts use the fragment size and reject overflow.
* `hw.model`, `hw.ncpu` (32-bit integer) and `hw.physmem` (unsigned long)
  come from `sysctlbyname`. Unavailable queries return `Aucun`.
* `CLOCK_REALTIME`, `CLOCK_MONOTONIC` and `CLOCK_UPTIME` have IDs 0, 4, 5.
  Network socket addresses include a length byte. `nfds_t` is 32-bit.
  The errno binding is **`__errno_location`**, not the inline helper `__error`.
* The POSIX thread adapter uses `libpthread.so.0`: on 6.4 the system selects
  the implementation behind that name; on 6.6 it is a compatibility shim
  and pthread is implemented by libc.
* Random bytes come from libc `arc4random_buf`; explicit memory clearing uses
  libc `explicit_bzero`. No guessed values are supplied if OS queries fail.

Primary sources: the DragonFly [6.4 headers](https://github.com/DragonFlyBSD/DragonFlyBSD/tree/fa3b19cbc1d785319e3359e67e3f806e59af267e/sys/sys)
and [6.6 headers](https://github.com/DragonFlyBSD/DragonFlyBSD/tree/d844531f21d4d37d591cd9e51c9e50cc8aa92df0/sys/sys),
notably dirent.h, utsname.h, statvfs.h, time.h, _termios.h, ttycom.h,
errno.h and poll.h. See also the [pthread library](https://github.com/DragonFlyBSD/DragonFlyBSD/blob/DragonFly_RELEASE_6_6/lib/libpthread/Makefile).

Native verification from the repository root:
```sh
cc -std=gnu11 -c tests/dragonfly_std/abi.c -o /tmp/clair-dragonfly-abi.o
clair compiler tests/dragonfly_std/systeme.clr --std std --cible x86_64-dragonfly --vérifier-mémoire -o /tmp/clair-dragonfly-systeme
/tmp/clair-dragonfly-systeme
```
Cross-compiling the fixture checks emitted code, not successful execution on
a DragonFly kernel.
