#include <sys/types.h>
#include <stddef.h>
#include <stdint.h>
#include <unistd.h>
#include <grp.h>
#include <pwd.h>
#include <stdio.h>

_Static_assert(sizeof(struct passwd) == 80, "passwd size");
_Static_assert(_Alignof(struct passwd) == 8, "passwd alignment");
_Static_assert(offsetof(struct passwd, pw_name) == 0, "name");
_Static_assert(offsetof(struct passwd, pw_uid) == 16, "uid");
_Static_assert(offsetof(struct passwd, pw_gid) == 20, "gid");
_Static_assert(offsetof(struct passwd, pw_change) == 24, "change");
_Static_assert(offsetof(struct passwd, pw_dir) == 48, "directory");
_Static_assert(offsetof(struct passwd, pw_shell) == 56, "shell");
_Static_assert(offsetof(struct passwd, pw_fields) == 72, "fields");
_Static_assert(sizeof(struct group) == 32, "group size");
_Static_assert(_Alignof(struct group) == 8, "group alignment");
_Static_assert(offsetof(struct group, gr_name) == 0, "group name");
_Static_assert(offsetof(struct group, gr_gid) == 16, "group gid");

int main(void) {
    struct passwd *pw = getpwuid(getuid());
    if (!pw || !pw->pw_name || !pw->pw_dir || !pw->pw_shell)
        return 1;
    printf("%s\n%s\n%s\n", pw->pw_name, pw->pw_dir, pw->pw_shell);
    struct group *gr = getgrgid(pw->pw_gid);
    if (!gr || !gr->gr_name)
        return 2;
    puts(gr->gr_name);
    return 0;
}
