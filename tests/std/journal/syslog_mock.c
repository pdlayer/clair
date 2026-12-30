// POSIX test sink: no real syslog traffic. Check the ABI before consuming varargs.
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <syslog.h>
#if LOG_USER != 8 || LOG_DEBUG != 7 || LOG_INFO != 6 || LOG_WARNING != 4 || LOG_ERR != 3
#error syslog constants differ from the Clair POSIX backend
#endif

// Use the ordinary _syslog symbol on Darwin, rather than the SDK's
// deployment-target-dependent alias (syslog$DARWIN_EXTSN).
#ifdef __APPLE__
static void syslog_mock(int priority, const char *fmt, ...);
extern void syslog_legacy(int, const char *, ...) __asm("_syslog");
__attribute__((used, section("__DATA,__interpose")))
static const struct {
    void (*replacement)(int, const char *, ...);
    void (*replacee)(int, const char *, ...);
} interpose = {syslog_mock, syslog_legacy};
static void syslog_mock(int priority, const char *fmt, ...)
#else
void syslog(int priority, const char *fmt, ...)
#endif
{
    if (strcmp(fmt, "%s") != 0 || LOG_FAC(priority) != LOG_FAC(LOG_USER))
        abort();
    va_list ap;
    va_start(ap, fmt);
    printf("%d %s\n", LOG_PRI(priority), va_arg(ap, const char *));
    va_end(ap);
}
