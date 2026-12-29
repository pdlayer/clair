/* Synthetic Linux-PAM callback ABI exercise: no PAM service or user lookup. */
#define _POSIX_C_SOURCE 200809L
#include <assert.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#if defined(__has_include)
# if __has_include(<security/pam_appl.h>)
#  include <security/pam_appl.h>
#  define HAVE_PAM_H 1
# endif
#endif
#ifndef HAVE_PAM_H
struct pam_message { int msg_style; const char *msg; };
struct pam_response { char *resp; int resp_retcode; };
struct pam_conv {
    int (*conv)(int, const struct pam_message **, struct pam_response **, void *);
    void *appdata_ptr;
};
#endif
struct dialogue { int (*handle)(int, const char *, char **, void *); void *ctx; };
extern int clair_linux_pam_conv(int, const struct pam_message **, struct pam_response **, void *);
static int handle(int style, const char *msg, char **out, void *ctx) {
    assert(ctx && msg && *out == NULL);
    if (style == 1 || style == 2) {
        *out = strdup(style == 1 ? "synthetic-A" : "");
        assert(*out != NULL);
    }
    ++*(int *)ctx;
    if (strcmp(msg, "fail") == 0) return 19;
    if (strcmp(msg, "missing") == 0) { free(*out); *out = NULL; }
    if (strcmp(msg, "extra") == 0) { *out = strdup("unwanted"); assert(*out); }
    return 0;
}
int main(void) {
    int calls = 0;
    struct dialogue app = {handle, &calls};
    struct pam_conv conv = {clair_linux_pam_conv, &app};
    struct pam_message msgs[4] = {{1,"dummy"}, {4,"note"}, {2,"empty"}, {3,"error"}};
    const struct pam_message *ptrs[] = {&msgs[0], &msgs[1], &msgs[2], &msgs[3]};
    struct pam_response *out = (void *)(uintptr_t)1;
    assert(conv.conv(4, ptrs, &out, conv.appdata_ptr) == 0);
    assert(calls == 4 && out && !strcmp(out[0].resp,"synthetic-A") && !out[1].resp);
    assert(out[2].resp && !*out[2].resp && !out[3].resp);
    for (int i=0;i<4;i++) { assert(out[i].resp_retcode == 0); free(out[i].resp); }
    free(out);
    /* Fail after an allocation: both the first and the failing answer are owned. */
    msgs[2].msg="fail"; assert(conv.conv(4,ptrs,&out,&app) == 19 && !out);
    msgs[2].msg="missing"; assert(conv.conv(4,ptrs,&out,&app) == 19 && !out);
    msgs[1].msg="extra"; assert(conv.conv(4,ptrs,&out,&app) == 19 && !out);
    msgs[1].msg_style=7; assert(conv.conv(4,ptrs,&out,&app) == 19 && !out);
    ptrs[1]=NULL; assert(conv.conv(4,ptrs,&out,&app) == 19 && !out);
    assert(conv.conv(0,ptrs,&out,&app) == 19 && !out);
    assert(conv.conv(33,ptrs,&out,&app) == 19 && !out);
    assert(conv.conv(1,NULL,&out,&app) == 19 && !out);
    assert(conv.conv(1,ptrs,NULL,&app) == 19);
    assert(conv.conv(1,ptrs,&out,NULL) == 19 && !out);
}
