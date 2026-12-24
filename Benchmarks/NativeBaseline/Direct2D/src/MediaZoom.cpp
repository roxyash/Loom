#include "Scene.h"
#include <unordered_map>

namespace {

constexpr float spacing = 2;

struct Tile {
    int hue = 0, photo = 0;
    bool video = false;
    std::wstring duration;
};

struct Box {
    float x = 0, y = 0, side = 0;
};

struct View {
    Layer layer, badge;
    Surface content;
    Box from, to;
    double start = -10;
    D2D1_MATRIX_3X2_F matrix {}, badgeMatrix {};
    D2D1_SIZE_F badgeSize {};
};

float remaining(double elapsed) {
    constexpr double response = 0.3, damping = 1 - 0.15, frequency = 6.283185307179586 / response;
    if (elapsed >= 2 * response) return 0;
    const double damped = frequency * std::sqrt(1 - damping * damping), decay = std::exp(-damping * frequency * elapsed);
    return float(decay * (std::cos(damped * elapsed) + damping * frequency / damped * std::sin(damped * elapsed)));
}

bool same(const D2D1_MATRIX_3X2_F &a, const D2D1_MATRIX_3X2_F &b) {
    return a._11 == b._11 && a._22 == b._22 && a._31 == b._31 && a._32 == b._32;
}

class MediaZoom : public Scene {
public:
    MediaZoom(Context context, const Script &script) : context(context), graphics(context.graphics) {
        script.each(L"items", [&](const Json &item) {
            const auto &photo = item[L"photo"].string;
            tiles.push_back({ item[L"hue"].integer(), photo.empty() ? 0 : std::stoi(photo.substr(photo.find(L':') + 1)) % Pictures::photos, item[L"video"].flag(), item[L"duration"].string });
        });
        list.count = [this] { return (int(tiles.size()) + columns - 1) / columns; };
        list.height = [this](int) { return cell + spacing; };
        list.view = context.height;
        arrange(4);

        Layer background = graphics.layer();
        backgroundSurface = graphics.surface(int(context.width), int(context.height));
        graphics.draw(backgroundSurface, [&](Painter &painter) { painter.fill(D2D1::RectF(0, 0, context.width, context.height), theme::background); });
        background.content(backgroundSurface);
        graphics.root.add(background);
        content = graphics.layer();
        content.clip(D2D1::RectF(0, 0, context.width, context.height));
        graphics.root.add(content);
        bar.attach(graphics, graphics.root, context.width, 0, context.height);
    }

    void apply(const Step &step, double time) override {
        if (step.kind == Step::Kind::Wheel) {
            list.scrollBy(-step.dy);
        } else if (step.slot == L"columns") {
            zoom(step.value.integer(), time);
        }
    }

    void arrived(const std::vector<unsigned long long> &keys) override {
        for (const auto key : keys) {
            const int number = int(key >> 32), width = int(key & 0xffffffff);
            if (width != side) continue;
            ID2D1Bitmap1 *photo = context.pictures.photo(number, width);
            if (!photo) continue;
            latest[number] = draw([&](Painter &painter, D2D1_RECT_F area) { painter.picture(photo, area, rounding()); });
            context.pictures.forget(number, width);
            for (auto &[index, view] : views)
                if (tiles[index].photo == number) show(view, latest[number]);
        }
    }

    void update(double time) override {
        list.settle();
        const float offset = scrolled(), pitch = cell + spacing;
        const int first = std::max(0, int(offset / pitch)) * columns;
        const int last = std::min(int(tiles.size()), (int((offset + context.height) / pitch) + 1) * columns);
        for (int index = first; index < last; index++)
            if (!views.count(index)) create(index);
        for (auto at = views.begin(); at != views.end();) {
            View &view = at->second;
            const Box box = current(view, time);
            const bool wanted = at->first >= first && at->first < last;
            if (!wanted && (box.y + box.side <= offset || box.y >= offset + context.height || remaining(time - view.start) == 0)) {
                content.remove(view.layer);
                at = views.erase(at);
                continue;
            }
            place(view, box, offset, remaining(time - view.start) == 0);
            ++at;
        }
        bar.update(list, time);
    }

private:
    float scrolled() const { return list.first * (cell + spacing) + list.offset; }

    Box target(int index) const {
        return { (index % columns) * (cell + spacing), (index / columns) * (cell + spacing), cell };
    }

    Box current(const View &view, double time) const {
        const float left = remaining(time - view.start);
        return { view.to.x + (view.from.x - view.to.x) * left, view.to.y + (view.from.y - view.to.y) * left, view.to.side + (view.from.side - view.to.side) * left };
    }

    Corners rounding() const {
        const float radius = columns < 9 ? 8.f : 2.f;
        return { radius, radius, radius, radius };
    }

    void arrange(int next) {
        columns = next;
        cell = std::max(0.f, (context.width - spacing * (columns - 1)) / columns);
        side = std::max(1, int(std::round(cell)));
    }

    void zoom(int next, double time) {
        if (next == columns) return;
        const float before = scrolled(), pitch = cell + spacing;
        const int anchor = std::max(0, int(before / pitch)) * columns;
        const float screen = (anchor / columns) * pitch - before;
        std::map<int, Box> old;
        for (const auto &[index, view] : views) {
            Box box = current(view, time);
            box.y -= before;
            old[index] = box;
        }
        arrange(next);
        list.first = 0;
        list.offset = before > 0.5f ? std::max(0.f, (anchor / columns) * (cell + spacing) - screen) : before;
        list.settle();
        const float after = scrolled();
        placeholders.clear();
        for (auto &[index, view] : views) {
            view.from = old[index];
            view.from.y += after;
            view.to = target(index);
            view.start = time;
            show(view, surface(tiles[index]));
        }
    }

    Surface draw(const std::function<void(Painter &, D2D1_RECT_F)> &body) {
        Surface made = graphics.surface(side, side);
        graphics.draw(made, [&](Painter &painter) { body(painter, D2D1::RectF(0, 0, float(side), float(side))); });
        return made;
    }

    Surface surface(const Tile &tile) {
        const auto found = latest.find(tile.photo);
        const bool fresh = found != latest.end() && found->second.width == side;
        if (!fresh) {
            if (ID2D1Bitmap1 *photo = context.pictures.photo(tile.photo, side)) {
                Surface made = draw([&](Painter &painter, D2D1_RECT_F area) { painter.picture(photo, area, rounding()); });
                context.pictures.forget(tile.photo, side);
                return latest[tile.photo] = made;
            }
        }
        if (found != latest.end()) return found->second;
        Surface &placeholder = placeholders[tile.hue];
        if (!placeholder)
            placeholder = draw([&](Painter &painter, D2D1_RECT_F area) { painter.fill(area, rounding(), hsl(float(tile.hue), 0.34f, 0.76f)); });
        return placeholder;
    }

    void show(View &view, const Surface &next) {
        if (view.content.surface == next.surface) return;
        view.content = next;
        view.layer.content(view.content);
        view.matrix = {};
    }

    const std::pair<Surface, D2D1_SIZE_F> &badge(const std::wstring &duration) {
        auto found = badges.find(duration);
        if (found != badges.end()) return found->second;
        auto text = Text::make(graphics, duration, { .size = 11, .weight = 500 });
        const D2D1_SIZE_F size { std::ceil(12 + text.width + 10), 19 };
        Surface made = graphics.surface(int(size.width), int(size.height));
        graphics.draw(made, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, size.width, size.height), 8.f, Color { 0, 0.5f });
            painter.icon(D2D1::RectF(6, 5, 13, 13));
            text.draw(painter, 16, (size.height - text.height) / 2, theme::white);
        });
        return badges.emplace(duration, std::pair { made, size }).first->second;
    }

    void create(int index) {
        const Tile &tile = tiles[index];
        View &view = views[index];
        view.layer = graphics.layer();
        view.from = view.to = target(index);
        show(view, surface(tile));
        if (tile.video) {
            const auto &[made, size] = badge(tile.duration);
            view.badge = graphics.layer();
            view.badge.content(made);
            view.badgeSize = size;
            view.layer.add(view.badge);
        }
        content.add(view.layer);
    }

    void place(View &view, const Box &box, float offset, bool settled) {
        const float drawn = float(view.content.width);
        const bool exact = settled && std::fabs(box.side - drawn) < 1;
        const float scale = exact ? 1.f : box.side / drawn;
        const float x = settled ? std::round(box.x) : box.x, y = settled ? std::round(box.y - offset) : box.y - offset;
        const D2D1_MATRIX_3X2_F matrix = D2D1::Matrix3x2F(scale, 0, 0, scale, x, y);
        if (same(matrix, view.matrix)) return;
        view.matrix = matrix;
        view.layer.transform(matrix);
        if (!view.badge) return;
        const float inverse = 1 / scale;
        const D2D1_MATRIX_3X2_F badge = D2D1::Matrix3x2F(inverse, 0, 0, inverse, drawn - (view.badgeSize.width + 5) * inverse, drawn - (view.badgeSize.height + 5) * inverse);
        if (same(badge, view.badgeMatrix)) return;
        view.badgeMatrix = badge;
        view.badge.transform(badge);
    }

    Context context;
    Graphics &graphics;
    std::vector<Tile> tiles;
    std::map<int, View> views;
    std::unordered_map<int, Surface> latest, placeholders;
    std::map<std::wstring, std::pair<Surface, D2D1_SIZE_F>> badges;
    List list;
    ScrollBar bar;
    Layer content;
    Surface backgroundSurface;
    float cell = 0;
    int columns = 0, side = 1;
};

}

std::unique_ptr<Scene> makeMediaZoom(Context context, const Script &script) { return std::make_unique<MediaZoom>(context, script); }
