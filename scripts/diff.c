#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>
/* diff A B : per step the pixels that differ, how many of them by more than one level, the largest channel step and the area; then the sums */
static int w, h;
static unsigned char *load(const char *folder, int step) {
    char path[512]; snprintf(path, sizeof path, "%s/%d.z", folder, step);
    FILE *f = fopen(path, "r"); if (!f) return NULL;
    int head[2]; if (fread(head, 4, 2, f) != 2) { fclose(f); return NULL; }
    w = head[0]; h = head[1]; uLongf n = (uLong)w * h * 4; unsigned char *raw = malloc(n), *packed = malloc(n + (n >> 8) + 4096);
    size_t got = fread(packed, 1, n + (n >> 8) + 4096, f); fclose(f);
    int rc = uncompress(raw, &n, packed, got); free(packed);
    if (rc) { free(raw); return NULL; }
    return raw;
}
int main(int argc, char **argv) {
    int equal = 0, missing = 0, first = -1, soft = 0; long most_pixels = 0; int most = 0;
    char line[1 << 16] = ""; size_t at = 0;
    for (int s = 0; s < 240; s++) {
        unsigned char *a = load(argv[1], s), *b = load(argv[2], s);
        if (!a || !b) { missing++; continue; }
        size_t n = (size_t)w * h * 4;
        if (!memcmp(a, b, n)) { equal++; free(a); free(b); continue; }
        long count = 0, hard = 0; int top = 0, x0 = w, y0 = h, x1 = 0, y1 = 0;
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
            size_t i = ((size_t)y * w + x) * 4; int here = 0;
            for (int c = 0; c < 3; c++) { int d = abs(a[i + c] - b[i + c]); if (d > here) here = d; }
            if (!here) continue;
            count++; hard += here > 1; if (here > top) top = here;
            if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
        }
        if (first < 0) first = s;
        if (top <= 1) soft++;
        if (count > most_pixels) most_pixels = count;
        if (top > most) most = top;
        at += snprintf(line + at, sizeof line - at, " %d:%ld/%ld/%d[%d,%d-%d,%d]", s, count, hard, top, x0, y0, x1, y1);
        if (at > sizeof line - 200) at = sizeof line - 200;
        free(a); free(b);
    }
    printf("== %s against %s: %d of 240 steps equal, %d missing, first other %d; other by one level only in %d steps; most pixels %ld, largest channel step %d\n  step:pixels/more than one level/largest[area]%s\n", argv[1], argv[2], equal, missing, first, soft, most_pixels, most, line);
    return 0;
}
