#include <sys/types.h>
#include <stddef.h>
#include <stdint.h>
#include <unistd.h>
#include <grp.h>
#include <pwd.h>
#include <stdio.h>
#include <inttypes.h>
#include <limits.h>
#include <errno.h>

_Static_assert(sizeof(struct passwd) == 72, "passwd size");
_Static_assert(_Alignof(struct passwd) == 8, "passwd alignment");
_Static_assert(offsetof(struct passwd, pw_name) == 0, "name");
_Static_assert(offsetof(struct passwd, pw_uid) == 16, "uid");
_Static_assert(offsetof(struct passwd, pw_gid) == 20, "gid");
_Static_assert(offsetof(struct passwd, pw_change) == 24, "change");
_Static_assert(offsetof(struct passwd, pw_dir) == 48, "directory");
_Static_assert(offsetof(struct passwd, pw_shell) == 56, "shell");
_Static_assert(offsetof(struct passwd, pw_expire) == 64, "expire");
_Static_assert(sizeof(struct group) == 32, "group size");
_Static_assert(_Alignof(struct group) == 8, "group alignment");
_Static_assert(offsetof(struct group, gr_name) == 0, "group name");
_Static_assert(offsetof(struct group, gr_gid) == 16, "group gid");

_Static_assert(sizeof(uid_t) == 4 && sizeof(gid_t) == 4, "id widths");
_Static_assert(ERANGE == 34 && ENOENT == 2 && EINVAL == 22 &&
               EAGAIN == 35 && EIO == 5 && E2BIG == 7, "Darwin errno");

int main(void) {
    printf("%" PRIu32 "\n%" PRIu32 "\n%" PRIu32 "\n%" PRIu32 "\n",
           (uint32_t)getuid(), (uint32_t)geteuid(), (uint32_t)getgid(), (uint32_t)getegid());
    struct passwd *pw = getpwuid(getuid());
    if (!pw || !pw->pw_name || !pw->pw_dir || !pw->pw_shell)
        return 1;
    printf("%s\n%s\n%s\n", pw->pw_name, pw->pw_dir, pw->pw_shell);
    struct group *gr = getgrgid(pw->pw_gid);
    if (!gr || !gr->gr_name)
        return 2;
    puts(gr->gr_name);
    gid_t gids[NGROUPS_MAX];
    int n = getgroups(NGROUPS_MAX, gids);
    if (n < 0)
        return 3;
    printf("%d\n", n);
    for (int i = 0; i < n; ++i)
        printf("%" PRIu32 "\n", (uint32_t)gids[i]);
    return 0;
}
