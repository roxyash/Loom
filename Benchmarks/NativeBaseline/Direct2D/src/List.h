#pragma once
#include "Graphics.h"

struct Place {
    int index;
    float y;
};

class List {
public:
    std::function<int()> count;
    std::function<float(int)> height;
    float view = 0;
    int first = 0;
    float offset = 0;

    void scrollBy(float delta);
    void toEnd();
    void settle();
    bool atEnd() const;
    std::vector<Place> visible() const;
};

class ScrollBar {
public:
    void attach(Graphics &graphics, Layer &parent, float right, float top, float view);
    void update(const List &list, double time);

private:
    Graphics *graphics = nullptr;
    Layer layer;
    Surface surface;
    float left = 0, top = 0, view = 0, size = 0;
    double moved = -10;
    int first = 0;
    float offset = 0;
    bool known = false;
};

struct Tween {
    float from = 0, to = 0;
    double start = -10;
    float duration = 0;

    void aim(float target, double time, float seconds) {
        from = value(time);
        to = target;
        start = time;
        duration = seconds;
    }
    void set(float target) { from = to = target, duration = 0; }
    float share(double time) const { return duration <= 0 ? 1.f : float(std::clamp((time - start) / duration, 0.0, 1.0)); }
    bool running(double time) const { return duration > 0 && time < start + duration; }
    float value(double time) const {
        const float p = share(time);
        const float eased = p < 0.5f ? 2 * p * p : 1 - 2 * (1 - p) * (1 - p);
        return from + (to - from) * eased;
    }
};
