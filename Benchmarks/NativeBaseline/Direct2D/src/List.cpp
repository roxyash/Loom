#include "List.h"

void List::scrollBy(float delta) {
    offset += delta;
    settle();
}

void List::settle() {
    const int total = count();
    if (total == 0) {
        first = 0;
        offset = 0;
        return;
    }
    if (first >= total) first = total - 1, offset = 0;
    while (offset < 0 && first > 0) offset += height(--first);
    if (offset < 0) offset = 0;
    while (first < total - 1 && offset >= height(first)) offset -= height(first++);
    float filled = -offset;
    for (int i = first; i < total && filled < view; i++) filled += height(i);
    if (filled < view) toEnd();
}

void List::toEnd() {
    float filled = 0;
    int index = count();
    while (index > 0 && filled < view) filled += height(--index);
    first = index;
    offset = std::max(0.f, filled - view);
}

bool List::atEnd() const {
    float filled = -offset;
    for (int i = first; i < count(); i++) {
        filled += height(i);
        if (filled > view + 0.5f) return false;
    }
    return true;
}

std::vector<Place> List::visible() const {
    std::vector<Place> made;
    float y = -offset;
    for (int i = first; i < count() && y < view; y += height(i), i++) made.push_back({ i, y });
    return made;
}

void ScrollBar::attach(Graphics &made, Layer &parent, float right, float y, float height) {
    graphics = &made;
    left = right - 9;
    top = y;
    view = height;
    layer = made.layer();
    layer.move(left, y + 3);
    layer.opacity(0);
    parent.add(layer);
}

void ScrollBar::update(const List &list, double time) {
    if (known && (list.first != first || std::fabs(list.offset - offset) > 0.01f)) moved = time;
    first = list.first;
    offset = list.offset;
    known = true;
    const double since = time - moved;
    layer.opacity(since < 0.7 ? 0.7f : float(std::max(0.0, 0.7 * (1 - (since - 0.7) / 0.25))));
    if (since >= 0.95 || list.count() == 0) return;
    const float row = std::max(1.f, list.height(list.first));
    const float content = row * list.count();
    const float thumb = std::floor(std::max(32.f, (view - 6) * view / std::max(view, content)));
    if (thumb != size) {
        size = thumb;
        graphics->recycle(std::move(surface));
        surface = graphics->surface(6, int(thumb));
        graphics->draw(surface, [&](Painter &painter) { painter.fill(D2D1::RectF(0, 0, 6, thumb), 3.f, Color { 0, 0.5f }); });
        layer.content(surface);
    }
    const float position = (list.first + list.offset / row) / list.count();
    const float share = std::clamp(position / std::max(0.0001f, 1 - view / std::max(view + 1, content)), 0.f, 1.f);
    layer.move(left, std::round(top + 3 + (view - 6 - thumb) * share));
}
