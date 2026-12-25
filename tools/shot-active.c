#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <stdbool.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <zlib.h>
/* shot.so: one picture of the window per step of the bench, named by the bench's own clock (time * 120 - 30), zlib level 1. SHOT_DIR, SHOT_TITLE, SHOT_WAIT ms */
static double (*host_tick)(void);
static void (*host_frame)(float, float, float, double);
static Display *d;
static int label = -1000, ticked_since;
static Window find(const char *title) {
    Window root, parent, *all = NULL, found = 0;
    unsigned count = 0;
    if (!XQueryTree(d, DefaultRootWindow(d), &root, &parent, &all, &count)) return 0;
    for (int i = (int)count - 1; i >= 0 && !found; i--) {
        XWindowAttributes a;
        char *name = NULL;
        if (!XGetWindowAttributes(d, all[i], &a) || a.map_state != IsViewable || a.width < 100) continue;
        if (XFetchName(d, all[i], &name) && name) { if (strstr(name, title)) found = all[i]; XFree(name); }
    }
    if (all) XFree(all);
    return found;
}
static void shoot(int step) {
    if (step < 0 || step >= 240) return;
    if (!d) d = XOpenDisplay(NULL);
    usleep(atoi(getenv("SHOT_WAIT") ? getenv("SHOT_WAIT") : "300") * 1000);
    Window window = find(getenv("SHOT_TITLE"));
    XWindowAttributes a;
    if (!window || !XGetWindowAttributes(d, window, &a)) { fprintf(stderr, "no window at %d\n", step); return; }
    XImage *image = XGetImage(d, window, 0, 0, a.width, a.height, AllPlanes, ZPixmap);
    if (!image) { fprintf(stderr, "no image at %d\n", step); return; }
    char path[512];
    snprintf(path, sizeof path, "%s/%d.z", getenv("SHOT_DIR"), step);
    uLongf size = compressBound((uLong)image->bytes_per_line * image->height);
    unsigned char *packed = malloc(size);
    compress2(packed, &size, (unsigned char *)image->data, (uLong)image->bytes_per_line * image->height, 1);
    FILE *file = fopen(path, "w");
    int head[2] = {a.width, a.height};
    fwrite(head, 4, 2, file); fwrite(packed, 1, size, file); fclose(file); free(packed);
    XDestroyImage(image);
}
static void framed(float w, float h, float scale, double time) {
    if (!ticked_since) label++;
    ticked_since = 0;
    host_frame(w, h, scale, time);
}
static double ticked(void) {
    shoot(label);
    double time = host_tick();
    label = (int)(time * 120 + 0.5) - 30;
    ticked_since = 1;
    return time;
}
void loom_host_on_tick(double (*tick)(void)) {
    static void (*f)(double (*)(void));
    if (!f) f = dlsym(RTLD_NEXT, "loom_host_on_tick");
    host_tick = tick;
    f(ticked);
}
bool loom_host_run(const char *title, float width, float height, void (*frame)(float, float, float, double), void (*mouse)(uint32_t, float, float, uint32_t, uint32_t, uint32_t), void (*scroll)(float, float, float, float, bool), void (*key)(uint32_t, uint32_t, uint32_t)) {
    static __typeof__(&loom_host_run) f;
    if (!f) f = dlsym(RTLD_NEXT, "loom_host_run");
    host_frame = frame;
    return f(title, width, height, framed, mouse, scroll, key);
}
bool loom_host_active(void) { static bool (*f)(void); static int last = -1; if (!f) f = dlsym(RTLD_NEXT, "loom_host_active"); (void)last; return true; }
