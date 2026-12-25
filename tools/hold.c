#include <X11/Xlib.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
static int quiet(Display *d, XErrorEvent *e) { return 0; }
int main(int argc, char **argv) {
    Display *d = XOpenDisplay(NULL);
    if (!d || argc < 3) return 1;
    XSetErrorHandler(quiet);
    long asked = 0, held = 0, set = 0;
    for (long turn = 0; turn < atol(argv[2]) * 100; turn++) {
        Window root = DefaultRootWindow(d), r, p, *all = NULL, mine = 0, now; unsigned n = 0; int revert;
        if (XQueryTree(d, root, &r, &p, &all, &n)) {
            for (int k = (int)n - 1; k >= 0 && !mine; k--) {
                XWindowAttributes a; char *name = NULL;
                if (!XGetWindowAttributes(d, all[k], &a) || a.map_state != IsViewable || a.width < 100) continue;
                if (XFetchName(d, all[k], &name) && name) { if (strstr(name, argv[1])) mine = all[k]; XFree(name); }
            }
            if (all) XFree(all);
        }
        if (mine) {
            XGetInputFocus(d, &now, &revert); asked++;
            if (now == mine) held++; else { XSetInputFocus(d, mine, RevertToParent, CurrentTime); XSync(d, False); set++; }
            if (turn % 200 == 0) { fprintf(stderr, "asked %ld held %ld set %ld\n", asked, held, set); }
        }
        if (getppid() == 1) break;
        usleep(10000);
    }
    return 0;
}
