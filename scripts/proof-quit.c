#include <X11/Xlib.h>
#include <stdlib.h>
int main(int c, char **v) {
    Display *d = XOpenDisplay(0); XEvent e = {0};
    e.xclient.type = ClientMessage; e.xclient.window = strtoul(v[1], 0, 0); e.xclient.format = 32;
    e.xclient.message_type = XInternAtom(d, "WM_PROTOCOLS", 0); e.xclient.data.l[0] = XInternAtom(d, "WM_DELETE_WINDOW", 0);
    XSendEvent(d, e.xclient.window, 0, 0, &e); XSync(d, 0); return 0;
}
