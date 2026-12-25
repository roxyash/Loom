#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <unistd.h>
#include <stdbool.h>
#include <spawn.h>
#include <sys/wait.h>
/* shotw.so: like shot.so for Wayland: grim writes the whole output once per step of the bench. SHOT_DIR, SHOT_WAIT ms */
extern char **environ;
static double (*host_tick)(void);
static void (*host_frame)(float, float, float, double);
static int label = -1000, ticked_since;
static void shoot(int step) {
    if (step < 0 || step >= 240) return;
    usleep(atoi(getenv("SHOT_WAIT") ? getenv("SHOT_WAIT") : "300") * 1000);
    char path[512]; snprintf(path, sizeof path, "%s/%d.png", getenv("SHOT_DIR"), step);
    char *args[] = {"env", "-u", "LD_PRELOAD", "grim", "-l", "1", path, NULL}; pid_t pid; int status = -1;
    if (posix_spawnp(&pid, "env", NULL, NULL, args, environ) || waitpid(pid, &status, 0) != pid || status) fprintf(stderr, "no picture at %d\n", step);
}
static void framed(float w, float h, float scale, double time) { if (!ticked_since) label++; ticked_since = 0; host_frame(w, h, scale, time); }
static double ticked(void) { shoot(label); double time = host_tick(); label = (int)(time * 120 + 0.5) - 30; ticked_since = 1; return time; }
void loom_host_on_tick(double (*tick)(void)) { static void (*f)(double (*)(void)); if (!f) f = dlsym(RTLD_NEXT, "loom_host_on_tick"); host_tick = tick; f(ticked); }
bool loom_host_run(const char *title, float width, float height, void (*frame)(float, float, float, double), void (*mouse)(uint32_t, float, float, uint32_t, uint32_t, uint32_t), void (*scroll)(float, float, float, float, bool), void (*key)(uint32_t, uint32_t, uint32_t)) {
    static __typeof__(&loom_host_run) f; if (!f) f = dlsym(RTLD_NEXT, "loom_host_run"); host_frame = frame; return f(title, width, height, framed, mouse, scroll, key);
}
