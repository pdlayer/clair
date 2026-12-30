/* Oracle indépendant : vérifie argv, envp et le terminal dans le nouvel ELF. */
#include <string.h>
#include <unistd.h>
#include <termios.h>
#include <sys/ioctl.h>

extern char **environ;

int main(int argc, char **argv) {
    if (argc != 4 || strcmp(argv[0], "nom choisi") ||
        strcmp(argv[1], " ;$(exit 77) *") || strcmp(argv[2], "") || argv[4])
        return 21;
    if (!environ[0] || strcmp(environ[0], "CLAIR=val=eur") || environ[1])
        return 22;
    if (!strcmp(argv[3], "pty")) {
        struct winsize ws;
        if (ioctl(0, TIOCGWINSZ, &ws) || ws.ws_row != 24 || ws.ws_col != 80)
            return 25;
        if (!isatty(0) || !isatty(1) || !isatty(2) || getsid(0) != getpid() ||
            tcgetpgrp(0) != getpgrp())
            return 23;
    }
    if (write(1, "ok", 2) != 2) return 24;
    return 37;
}
