/* Native NetBSD/amd64 ABI assertions and filesystem fixture. */
#define _NETBSD_SOURCE 1
#include <sys/stat.h>
#include <sys/types.h>
#include <fcntl.h>
#include <grp.h>
#include <pwd.h>
#include <stddef.h>
#include <stdio.h>
#include <unistd.h>
#include <errno.h>

_Static_assert(sizeof(struct stat) == 152, "stat size");
_Static_assert(_Alignof(struct stat) == 8, "stat alignment");
_Static_assert(offsetof(struct stat, st_mode) == 8, "mode offset");
_Static_assert(sizeof(mode_t) == 4, "mode width");
_Static_assert(offsetof(struct stat, st_mtim) == 64, "mtime offset");
_Static_assert(offsetof(struct timespec, tv_nsec) == 8, "nanoseconds offset");
_Static_assert(sizeof(time_t) == 8 && sizeof(long) == 8, "time widths");
_Static_assert(offsetof(struct stat, st_size) == 112, "size offset");
_Static_assert(sizeof(off_t) == 8, "off_t width");
_Static_assert(sizeof(struct passwd) == 72, "passwd size");
_Static_assert(offsetof(struct passwd, pw_uid) == 16, "passwd uid");
_Static_assert(offsetof(struct passwd, pw_gid) == 20, "passwd gid");
_Static_assert(offsetof(struct passwd, pw_dir) == 48, "passwd dir");
_Static_assert(offsetof(struct passwd, pw_shell) == 56, "passwd shell");
_Static_assert(sizeof(struct group) == 32, "group size");
_Static_assert(offsetof(struct group, gr_gid) == 16, "group gid");
_Static_assert(offsetof(struct group, gr_mem) == 24, "group members");
_Static_assert(ENOENT == 2 && EINTR == 4 && EACCES == 13 && ENOTDIR == 20 &&
    ELOOP == 62 && ENOSYS == 78 && ENOTSUP == 86 && EOPNOTSUPP == 45 &&
    EAGAIN == 35 && ERANGE == 34 && EPERM == 1, "errno values");

/* Create a precise mtime without depending on nonportable touch flags. */
int main(void) {
    const struct timespec temps[2] = {{984123, 105929606}, {984123, 105929606}};
    if (utimensat(AT_FDCWD, "fichier", temps, 0) == -1) {
        perror("utimensat");
        return 1;
    }
    return 0;
}
