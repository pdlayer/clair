/* On OpenBSD amd64 compare the native C ABI with the LP64 layouts in std. */
#include <sys/stat.h>
#include <sys/types.h>
#include <stddef.h>
#include <pwd.h>
#include <fcntl.h>
#include <grp.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

_Static_assert(sizeof(struct stat) == 128 && _Alignof(struct stat) == 8,
    "struct stat size or alignment");
_Static_assert(offsetof(struct stat, st_mode) == 0 && sizeof(mode_t) == 4,
    "st_mode");
_Static_assert(offsetof(struct stat, st_mtim) == 48 &&
    sizeof(struct timespec) == 16 && offsetof(struct timespec, tv_nsec) == 8,
    "st_mtim");
_Static_assert(offsetof(struct stat, st_size) == 80 && sizeof(off_t) == 8,
    "st_size");
_Static_assert(sizeof(struct passwd) == 72 && _Alignof(struct passwd) == 8,
    "passwd size or alignment");
_Static_assert(offsetof(struct passwd, pw_name) == 0 &&
    offsetof(struct passwd, pw_uid) == 16 && offsetof(struct passwd, pw_gid) == 20 &&
    offsetof(struct passwd, pw_dir) == 48 && offsetof(struct passwd, pw_shell) == 56,
    "passwd fields");
_Static_assert(sizeof(struct group) == 32 && _Alignof(struct group) == 8 &&
    offsetof(struct group, gr_gid) == 16 && offsetof(struct group, gr_name) == 0,
    "group fields");
_Static_assert(sizeof(uid_t) == 4 && sizeof(gid_t) == 4, "uid/gid");
_Static_assert(EPERM == 1 && ENOENT == 2 && EINTR == 4 && EIO == 5 &&
    EACCES == 13 && ENOTDIR == 20 && EINVAL == 22 && ERANGE == 34 &&
    EAGAIN == 35 && EOPNOTSUPP == 45 && ELOOP == 62 && ENOSYS == 78 &&
    ENOTSUP == 91, "errno numbers");

int
main(void)
{
    FILE *f = fopen("fichier", "wb");
    struct timespec times[2] = {{984123, 105929606}, {984123, 105929606}};
    if (f == NULL || fwrite("a\0z", 1, 3, f) != 3 || fclose(f) != 0 ||
        chmod("fichier", 0640) != 0 || utimensat(AT_FDCWD, "fichier", times, 0) != 0 ||
        symlink("fichier", "lien") != 0 || symlink("absent", "cassé") != 0 ||
        symlink("boucle", "boucle") != 0 || mkfifo("tube", 0600) != 0 ||
        symlink(".", "dossier") != 0) {
        perror("fixtures");
        return 1;
    }
    struct passwd *pw = getpwuid(getuid());
    struct group *gr = getgrgid(getgid());
    if (!pw || !gr)
        return 2;
    /* Compare ordinary account fields and group name with the Clair test. */
    printf("%u\n%u\n%s\n%s\n%s\n%u\n%s\n",
        pw->pw_uid, pw->pw_gid, pw->pw_name, pw->pw_dir, pw->pw_shell,
        gr->gr_gid, gr->gr_name);
    return 0;
}
