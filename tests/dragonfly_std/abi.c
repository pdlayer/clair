/* On a DragonFly amd64 machine: cc -std=gnu11 -c tests/dragonfly_std/abi.c
   No linking, system state or special privileges are required. */
#ifndef __DragonFly__
#error Requires DragonFly amd64 system headers
#endif
#include <stddef.h>
#include <sys/types.h>
#include <sys/time.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/statvfs.h>
#include <sys/utsname.h>
#include <sys/dirent.h>
#include <sys/poll.h>
#include <sys/errno.h>
#include <netinet/in.h>
#include <netdb.h>
#include <pthread.h>
#include <termios.h>

#define LAYOUT(T, F, O) _Static_assert(offsetof(struct T,F) == (O), #T "." #F)
_Static_assert(sizeof(void *) == 8 && sizeof(long) == 8, "LP64");
_Static_assert(sizeof(struct utsname) == 160 && SYS_NMLN == 32, "uname");
LAYOUT(utsname,nodename,32); LAYOUT(utsname,release,64); LAYOUT(utsname,machine,128);
LAYOUT(dirent,d_name,16);
_Static_assert(sizeof(struct statvfs) == 160 && _Alignof(struct statvfs) == 8, "statvfs");
LAYOUT(statvfs,f_bsize,0); LAYOUT(statvfs,f_frsize,8);
LAYOUT(statvfs,f_blocks,16); LAYOUT(statvfs,f_bavail,32);
_Static_assert(sizeof(struct timespec) == 16 && sizeof(struct timeval) == 16, "clocks");
_Static_assert(CLOCK_REALTIME == 0 && CLOCK_MONOTONIC == 4 && CLOCK_UPTIME == 5, "clock ids");
_Static_assert(sizeof(struct termios) <= 72, "termios capacity");
LAYOUT(termios,c_lflag,12); LAYOUT(termios,c_cc[VMIN],32); LAYOUT(termios,c_cc[VTIME],33);
_Static_assert((ECHO|ICANON) == 0x108 && TIOCGWINSZ == 0x40087468, "tty flags");
_Static_assert(sizeof(struct pollfd) == 8 && sizeof(nfds_t) == 4, "poll");
_Static_assert(sizeof(struct sockaddr_in) == 16 && AF_INET == 2 && SOCK_STREAM == 1, "socket");
LAYOUT(sockaddr_in,sin_len,0); LAYOUT(sockaddr_in,sin_family,1); LAYOUT(sockaddr_in,sin_port,2); LAYOUT(sockaddr_in,sin_addr,4);
_Static_assert(SOL_SOCKET == 0xffff && SO_REUSEADDR == 4 && SO_RCVTIMEO == 0x1006 && SO_SNDTIMEO == 0x1005, "socket options");
LAYOUT(hostent,h_addr_list,24);
_Static_assert(sizeof(pthread_t) == 8 && sizeof(pthread_mutex_t) <= 128 && sizeof(pthread_cond_t) <= 128, "pthread storage");
int *(*const binding_errno)(void) = __errno_location;
