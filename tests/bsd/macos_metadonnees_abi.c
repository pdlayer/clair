/* Native SDK layout check and fixture setup (requires macOS >= 10.13).
 * Does not rely on GNU touch or on a filesystem's symlink timestamp precision. */
#include <stddef.h>
#include <stdio.h>
#include <sys/stat.h>
#include <errno.h>
#include <fcntl.h>
#include <time.h>

_Static_assert(sizeof(struct stat) == 144, "stat size");
_Static_assert(_Alignof(struct stat) == 8, "stat alignment");
_Static_assert(offsetof(struct stat, st_mode) == 4, "mode offset");
_Static_assert(sizeof(((struct stat *)0)->st_mode) == 2, "mode width");
_Static_assert(offsetof(struct stat, st_mtimespec.tv_sec) == 48, "mtime seconds offset");
_Static_assert(offsetof(struct stat, st_mtimespec.tv_nsec) == 56, "mtime nsec offset");
_Static_assert(sizeof(((struct stat *)0)->st_mtimespec.tv_sec) == 8, "mtime seconds width");
_Static_assert(sizeof(((struct stat *)0)->st_mtimespec.tv_nsec) == 8, "mtime nsec width");
_Static_assert(offsetof(struct stat, st_size) == 96, "size offset");
_Static_assert(sizeof(((struct stat *)0)->st_size) == 8, "size width");
_Static_assert(ENOENT == 2 && ENOTDIR == 20 && EPERM == 1 && EACCES == 13 &&
               EINTR == 4 && ELOOP == 62 && ENOTSUP == 45 && ENOSYS == 78 &&
               EOPNOTSUPP == 102, "Darwin errno values");

int main(void) {
    const struct timespec ts[2] = {{984123, 105929606}, {984123, 105929606}};
    if (utimensat(AT_FDCWD, "fichier", ts, 0) != 0) {
        perror("utimensat");
        return 1;
    }
    struct stat st;
    if (stat("fichier", &st) != 0) {
        perror("stat");
        return 2;
    }
    if (st.st_mtimespec.tv_sec != ts[1].tv_sec ||
        st.st_mtimespec.tv_nsec != ts[1].tv_nsec) {
        fputs("filesystem cannot preserve the fixture nanosecond mtime\n", stderr);
        return 3;
    }
    return 0;
}
