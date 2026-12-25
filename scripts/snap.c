#define _GNU_SOURCE
#include <dirent.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>
/* writes counters of the process to SNAP at every read of the process CPU clock (the bench reads it before step 0 and after step 259) and at exit */
static int count;
static size_t whole(const char *path, char *to, size_t size) {
    int f = open(path, O_RDONLY); if (f < 0) return 0;
    size_t n = 0; ssize_t k; while (n < size - 1 && (k = read(f, to + n, size - 1 - n)) > 0) n += k;
    close(f); to[n] = 0; return n;
}
static double mono(void) { struct timespec t; syscall(SYS_clock_gettime, CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static void snap(const char *when) {
    const char *path = getenv("SNAP"); if (!path) return;
    int f = open(path, O_WRONLY | O_CREAT | O_APPEND, 0644); if (f < 0) return;
    static char text[8192]; struct rusage u; getrusage(RUSAGE_SELF, &u);
    dprintf(f, "snap %s %d user %.6f sys %.6f vol %ld invol %ld minflt %ld mono %.6f\n", when, count, u.ru_utime.tv_sec + u.ru_utime.tv_usec / 1e6, u.ru_stime.tv_sec + u.ru_stime.tv_usec / 1e6, u.ru_nvcsw, u.ru_nivcsw, u.ru_minflt, mono());
    if (whole("/proc/self/status", text, sizeof text))
        for (char *l = strtok(text, "\n"); l; l = strtok(NULL, "\n")) if (!strncmp(l, "VmHWM", 5) || !strncmp(l, "VmRSS", 5) || !strncmp(l, "Rss", 3) || !strncmp(l, "Threads", 7)) dprintf(f, "mem %s\n", l);
    DIR *d = opendir("/proc/self/task"); struct dirent *e;
    while (d && (e = readdir(d))) {
        if (e->d_name[0] == '.') continue;
        char p[300], s[256] = "", c[64] = "", st[4096] = ""; snprintf(p, sizeof p, "/proc/self/task/%s/schedstat", e->d_name); whole(p, s, sizeof s);
        snprintf(p, sizeof p, "/proc/self/task/%s/comm", e->d_name); whole(p, c, sizeof c); c[strcspn(c, "\n")] = 0;
        snprintf(p, sizeof p, "/proc/self/task/%s/status", e->d_name); whole(p, st, sizeof st);
        long v = 0, i = 0; char *q = strstr(st, "\nvoluntary_ctxt_switches:"); if (q) sscanf(q, "\nvoluntary_ctxt_switches: %ld", &v); q = strstr(st, "\nnonvoluntary_ctxt_switches:"); if (q) sscanf(q, "\nnonvoluntary_ctxt_switches: %ld", &i);
        s[strcspn(s, "\n")] = 0; dprintf(f, "task %s | %s | %s | %ld %ld\n", e->d_name, c, s, v, i);
    }
    if (d) closedir(d); close(f);
}
int clock_gettime(clockid_t id, struct timespec *t) {
    static int (*real)(clockid_t, struct timespec *);
    if (!real) real = dlsym(RTLD_NEXT, "clock_gettime");
    if (id != CLOCK_PROCESS_CPUTIME_ID) return real(id, t);
    count++; if (count <= 2) snap("clock");
    int r = real(id, t); if (count > 2) snap("clock"); return r;
}
__attribute__((destructor)) static void end(void) { snap("exit"); }
