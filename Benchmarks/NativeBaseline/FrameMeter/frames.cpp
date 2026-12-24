#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <csignal>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <sys/wait.h>
#include <unistd.h>

static uint64_t hashed(const XImage *image, int width, int height)
{
    uint64_t hash = 1469598103934665603ull;
    for (int y = 0; y < height; y++) {
        const auto *row = reinterpret_cast<const uint32_t *>(image->data + y * image->bytes_per_line);
        for (int x = 0; x < width; x++) hash = (hash ^ (row[x] & 0xffffff)) * 1099511628211ull;
    }
    return hash;
}

static XImage *settled(Display *display, int screen, int left, int top, int width, int height, uint64_t &hash)
{
    XImage *image = XGetImage(display, RootWindow(display, screen), left, top, width, height, AllPlanes, ZPixmap);
    if (!image) return nullptr;
    hash = hashed(image, width, height);
    for (int equal = 0, tries = 0; equal < 2 && tries < 50; tries++) {
        usleep(15000);
        XImage *next = XGetImage(display, RootWindow(display, screen), left, top, width, height, AllPlanes, ZPixmap);
        if (!next) return image;
        const uint64_t now = hashed(next, width, height);
        equal = now == hash ? equal + 1 : 0;
        hash = now;
        XDestroyImage(image);
        image = next;
    }
    return image;
}

int main(int count, char **arguments)
{
    if (count < 5) return fprintf(stderr, "usage: frames <width> <height> <frames> <folder> <program> [arguments]\n"), 2;
    const int width = atoi(arguments[1]), height = atoi(arguments[2]), frames = atoi(arguments[3]);
    const std::string folder = arguments[4];
    Display *display = XOpenDisplay(nullptr);
    if (!display) return fprintf(stderr, "no display\n"), 1;
    const int screen = DefaultScreen(display);
    const bool atOrigin = getenv("FRAMES_ORIGIN");
    const int left = atOrigin ? 0 : (DisplayWidth(display, screen) - width) / 2, top = atOrigin ? 0 : (DisplayHeight(display, screen) - height) / 2;
    const pid_t child = fork();
    if (!child) {
        execvp(arguments[5], arguments + 5);
        _exit(127);
    }
    for (int frame = 0; frame < frames; frame++) {
        int status = 0;
        if (waitpid(child, &status, WUNTRACED) != child || !WIFSTOPPED(status)) return fprintf(stderr, "ended at frame %d\n", frame), 1;
        uint64_t hash = 0;
        XImage *image = settled(display, screen, left, top, width, height, hash);
        if (!image) return 1;
        printf("%d %016llx\n", frame, static_cast<unsigned long long>(hash));
        if (getenv("FRAMES_SAVE") && atoi(getenv("FRAMES_SAVE")) == frame) {
            FILE *file = fopen((folder + "/" + std::to_string(frame) + ".bgra").c_str(), "wb");
            for (int y = 0; y < height; y++) fwrite(image->data + y * image->bytes_per_line, 4, width, file);
            fclose(file);
        }
        XDestroyImage(image);
        kill(child, SIGCONT);
    }
    kill(child, SIGKILL);
    waitpid(child, nullptr, 0);
}
