#include <stdio.h>
#include <string.h>
#include <time.h>
#include <stdint.h>
#include <linux/input-event-codes.h>
#include <wayland-client.h>
#include "vp.h"
/* vptr W H : a virtual pointer for a headless compositor, reads "move x y", "click left|right", "wheel n" from stdin */
static struct zwlr_virtual_pointer_manager_v1 *manager;
static void global(void *d, struct wl_registry *r, uint32_t name, const char *i, uint32_t v) { if (!strcmp(i, zwlr_virtual_pointer_manager_v1_interface.name)) manager = wl_registry_bind(r, name, &zwlr_virtual_pointer_manager_v1_interface, 1); }
static void gone(void *d, struct wl_registry *r, uint32_t name) {}
static uint32_t now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000 + t.tv_nsec / 1000000; }
int main(int c, char **v) {
    struct wl_display *d = wl_display_connect(NULL); if (!d || c < 3) return 1;
    struct wl_registry *r = wl_display_get_registry(d); static const struct wl_registry_listener l = {global, gone}; wl_registry_add_listener(r, &l, NULL); wl_display_roundtrip(d);
    if (!manager) return 2;
    struct zwlr_virtual_pointer_v1 *p = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(manager, NULL); int w, h; sscanf(v[1], "%d", &w); sscanf(v[2], "%d", &h);
    wl_display_roundtrip(d); char line[99], word[20]; int a, b;
    while (fgets(line, sizeof line, stdin)) {
        if (sscanf(line, "move %d %d", &a, &b) == 2) zwlr_virtual_pointer_v1_motion_absolute(p, now(), a, b, w, h);
        else if (sscanf(line, "click %19s", word) == 1) { int k = word[0] == 'r' ? BTN_RIGHT : BTN_LEFT; zwlr_virtual_pointer_v1_button(p, now(), k, 1); zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); zwlr_virtual_pointer_v1_button(p, now() + 20, k, 0); }
        else if (sscanf(line, "wheel %d", &a) == 1) { zwlr_virtual_pointer_v1_axis_source(p, 0); zwlr_virtual_pointer_v1_axis_discrete(p, now(), 0, wl_fixed_from_int(15 * a), a); }
        zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d);
    }
}
