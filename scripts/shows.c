#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
/* counts what the Vulkan driver sends to the X server; one line per call on stderr */
typedef struct { unsigned sequence; } cookie;
#define SAY(name, ...) do { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); fprintf(stderr, "x11 %s %.6f ", name, t.tv_sec + t.tv_nsec / 1e9); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } while (0)
cookie xcb_present_pixmap(void *c, uint32_t w, uint32_t p, uint32_t serial, uint32_t valid, uint32_t update, int16_t x, int16_t y, uint32_t crtc, uint32_t wf, uint32_t idle, uint32_t opt, uint64_t msc, uint64_t div, uint64_t rem, uint32_t n, const void *notes) {
    static cookie (*real)(void *, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, int16_t, int16_t, uint32_t, uint32_t, uint32_t, uint32_t, uint64_t, uint64_t, uint64_t, uint32_t, const void *);
    if (!real) real = dlsym(RTLD_NEXT, "xcb_present_pixmap");
    SAY("present", "window %x pixmap %x serial %u options %u msc %llu", w, p, serial, opt, (unsigned long long)msc);
    return real(c, w, p, serial, valid, update, x, y, crtc, wf, idle, opt, msc, div, rem, n, notes);
}
cookie xcb_put_image(void *c, uint8_t f, uint32_t d, uint32_t gc, uint16_t w, uint16_t h, int16_t x, int16_t y, uint8_t pad, uint8_t depth, uint32_t len, const uint8_t *data) {
    static cookie (*real)(void *, uint8_t, uint32_t, uint32_t, uint16_t, uint16_t, int16_t, int16_t, uint8_t, uint8_t, uint32_t, const uint8_t *);
    if (!real) real = dlsym(RTLD_NEXT, "xcb_put_image");
    SAY("put", "to %x %ux%u at %d %d", d, w, h, x, y); return real(c, f, d, gc, w, h, x, y, pad, depth, len, data);
}
cookie xcb_shm_put_image(void *c, uint32_t d, uint32_t gc, uint16_t tw, uint16_t th, uint16_t sx, uint16_t sy, uint16_t w, uint16_t h, int16_t x, int16_t y, uint8_t depth, uint8_t format, uint8_t send, uint32_t seg, uint32_t off) {
    static cookie (*real)(void *, uint32_t, uint32_t, uint16_t, uint16_t, uint16_t, uint16_t, uint16_t, uint16_t, int16_t, int16_t, uint8_t, uint8_t, uint8_t, uint32_t, uint32_t);
    if (!real) real = dlsym(RTLD_NEXT, "xcb_shm_put_image");
    SAY("shmput", "to %x %ux%u at %d %d", d, w, h, x, y); return real(c, d, gc, tw, th, sx, sy, w, h, x, y, depth, format, send, seg, off);
}
