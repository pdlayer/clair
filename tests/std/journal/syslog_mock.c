// Linux test sink: no real syslog traffic. Check the ABI before consuming varargs.
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <syslog.h>
void syslog(int priority, const char *fmt, ...) {
    if (strcmp(fmt, "%s") != 0 || LOG_FAC(priority) != LOG_FAC(LOG_USER))
        abort();
    va_list ap;
    va_start(ap, fmt);
    printf("%d %s\n", LOG_PRI(priority), va_arg(ap, const char *));
    va_end(ap);
}
