#include <sys/stat.h>
#include <sys/types.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <unistd.h>

_Static_assert(sizeof(void *) == 8 && sizeof(long) == 8, "LP64 only");
_Static_assert(sizeof(struct stat) == 224, "FreeBSD INO64 stat size");
_Static_assert(_Alignof(struct stat) == 8, "FreeBSD stat alignment");
_Static_assert(offsetof(struct stat, st_mode) == 24, "mode offset");
_Static_assert(sizeof(((struct stat *)0)->st_mode) == 2, "mode width");
_Static_assert(offsetof(struct stat, st_mtim.tv_sec) == 64, "seconds offset");
_Static_assert(offsetof(struct stat, st_mtim.tv_nsec) == 72, "nanoseconds offset");
_Static_assert(sizeof(((struct stat *)0)->st_mtim.tv_sec) == 8, "seconds width");
_Static_assert(sizeof(((struct stat *)0)->st_mtim.tv_nsec) == 8, "nanoseconds width");
_Static_assert(offsetof(struct stat, st_size) == 112, "size offset");
_Static_assert(sizeof(((struct stat *)0)->st_size) == 8, "size width");
_Static_assert(AT_FDCWD == -100 && AT_SYMLINK_NOFOLLOW == 0x200, "fstatat flags");

int main(void) {
    struct timespec times[2] = {{984123, 105929606}, {984123, 105929606}};
    FILE *f;
    if (!dlvsym(RTLD_DEFAULT, "fstatat", "FBSD_1.5"))
        return 1;
    f = fopen("fichier", "wb");
    if (!f)
        return 2;
    if (fwrite("a\0z", 1, 3, f) != 3 || fclose(f))
        return 3;
    if (chmod("fichier", 0640) || utimensat(AT_FDCWD, "fichier", times, 0))
        return 4;
    if (symlink("fichier", "lien") || symlink("absent", "cassé") ||
        symlink("boucle", "boucle") || mkfifo("tube", 0600))
        return 5;
    return 0;
}
