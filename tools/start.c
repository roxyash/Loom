#define _GNU_SOURCE
#include <dlfcn.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <valgrind/callgrind.h>
/* starts callgrind's instrumentation at the first connection to the X server */
int connect(int fd, const struct sockaddr *address, socklen_t size) {
    static int (*real)(int, const struct sockaddr *, socklen_t);
    static int on;
    if (!real) real = dlsym(RTLD_NEXT, "connect");
    if (!on && address && address->sa_family == AF_UNIX) {
        const char *path = ((const struct sockaddr_un *)address)->sun_path;
        if (strstr(path[0] ? path : path + 1, "X11-unix")) { on = 1; CALLGRIND_START_INSTRUMENTATION; }
    }
    return real(fd, address, size);
}
