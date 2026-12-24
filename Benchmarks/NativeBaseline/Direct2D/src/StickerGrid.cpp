#include "Scene.h"
#include <set>

namespace {

constexpr int columns = 5;
constexpr float headerHeight = 36, headerPitch = 44, rowHeight = 92, top = 40, inset = 8, sticker = 76;

struct Tile {
    int id = 0, hue = 0;
};

struct Line {
    int section = -1, first = 0, count = 0;
    bool header = false;
};

struct Row {
    Layer layer;
    Surface surface;
    std::vector<Sprite> sprites;
};

class StickerGrid : public Scene {
public:
    StickerGrid(Context context, const Script &script) : context(context), graphics(context.graphics), wide(context.width - 2 * inset), cell((context.width - 2 * inset - 32) / columns) {
        int section = -1;
        script.each(L"items", [&](const Json &item) {
            total++;
            if (item[L"header"].flag()) {
                section = int(titles.size());
                titles.push_back(item[L"title"].string);
                lines.push_back({ section, 0, 0, true });
                return;
            }
            if (lines.empty() || lines.back().header || lines.back().count == columns) lines.push_back({ section, int(tiles.size()), 0, false });
            lines.back().count++;
            tiles.push_back({ item[L"id"].integer(), item[L"hue"].integer() });
        });
        list.count = [this] { return int(lines.size()); };
        list.height = [this](int i) { return lines[i].header ? headerPitch : rowHeight; };
        list.view = context.height - top;

        head = graphics.layer();
        headSurface = graphics.surface(int(context.width), int(top));
        graphics.draw(headSurface, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, context.width, top), theme::background);
            auto title = Text::make(graphics, L"Stickers", { .size = 15, .weight = 600 });
            title.draw(painter, 12, (top - title.height) / 2, theme::text);
            auto count = Text::make(graphics, std::to_wstring(total), { .size = 13 });
            count.draw(painter, context.width - 12 - count.width, (top - count.height) / 2, theme::secondary);
        });
        head.content(headSurface);
        Layer background = graphics.layer();
        backgroundSurface = graphics.surface(int(context.width), int(context.height));
        graphics.draw(backgroundSurface, [&](Painter &painter) { painter.fill(D2D1::RectF(0, 0, context.width, context.height), theme::background); });
        background.content(backgroundSurface);
        graphics.root.add(background);
        graphics.root.add(head);
        content = graphics.layer();
        content.move(inset, top);
        content.clip(D2D1::RectF(0, 0, wide, context.height - top));
        graphics.root.add(content);
        front = graphics.layer();
        front.move(inset, top);
        front.clip(D2D1::RectF(0, 0, wide, context.height - top));
        graphics.root.add(front);
        front.add(pinned = graphics.layer());
        bar.attach(graphics, graphics.root, context.width - inset, top, context.height - top);
    }

    void apply(const Step &step, double time) override {
        if (step.kind == Step::Kind::Wheel) {
            list.scrollBy(-step.dy);
        } else if (step.slot == L"pressed") {
            const int next = step.value.integer();
            if (next == pressed) return;
            released = pressed;
            release.from = press.value(time);
            release.to = 1;
            release.start = time;
            release.duration = 0.5f;
            pressed = next;
            press.from = 1;
            press.to = 1.3f;
            press.start = time;
            press.duration = 0.5f;
        }
    }

    void update(double time) override {
        list.settle();
        const auto visible = list.visible();
        std::set<int> wanted;
        for (const auto &place : visible) wanted.insert(place.index);
        for (auto at = rows.begin(); at != rows.end();) {
            if (wanted.count(at->first)) {
                ++at;
                continue;
            }
            content.remove(at->second.layer);
            graphics.recycle(std::move(at->second.surface));
            at = rows.erase(at);
        }
        const int shown = int(std::floor(time * 120 + 0.5)) / 2;
        for (const auto &place : visible) {
            auto found = rows.find(place.index);
            if (found == rows.end()) found = create(place.index);
            Row &row = found->second;
            row.layer.move(0, std::round(place.y));
            const Line &line = lines[place.index];
            for (int column = 0; column < int(row.sprites.size()); column++) {
                const Tile &tile = tiles[line.first + column];
                const float scale = tile.id == pressed ? back(press, time) : tile.id == released ? back(release, time) : 1.f;
                row.sprites[column].place(context.pictures, tile.hue % Pictures::stickers, (shown + tile.hue) % Pictures::frames, sticker, scale);
            }
        }
        updatePinned(visible);
        bar.update(list, time);
    }

private:
    static float back(const Tween &tween, double time) {
        const float p = tween.share(time) - 1, overshoot = 1.70158f;
        const float eased = p * p * ((overshoot + 1) * p + overshoot) + 1;
        return tween.from + (tween.to - tween.from) * eased;
    }

    void header(Painter &painter, const std::wstring &title) {
        painter.fill(D2D1::RectF(0, 0, wide, headerHeight), theme::background);
        auto name = Text::make(graphics, title, { .size = 13, .weight = 600 });
        name.draw(painter, 6, (headerHeight - name.height) / 2, theme::text);
        auto add = Text::make(graphics, L"ADD", { .size = 12, .weight = 700 });
        const float width = add.width + 24, left = wide - 6 - width;
        painter.fill(D2D1::RectF(left, 6, left + width, 30), 12.f, theme::accent);
        add.draw(painter, left + 12, 6 + (24 - add.height) / 2, theme::white);
    }

    std::map<int, Row>::iterator create(int index) {
        const Line &line = lines[index];
        auto found = rows.try_emplace(index).first;
        Row &row = found->second;
        row.layer = graphics.layer();
        if (line.header) {
            row.surface = graphics.surface(int(wide), int(headerHeight));
            graphics.draw(row.surface, [&](Painter &painter) { header(painter, titles[line.section]); });
            row.layer.content(row.surface);
        } else {
            row.sprites.resize(line.count);
            for (int column = 0; column < line.count; column++) {
                Sprite &sprite = row.sprites[column];
                sprite.layer = graphics.layer();
                sprite.layer.move(std::round(column * (cell + 8) + (cell - sticker) / 2), 4);
                row.layer.add(sprite.layer);
            }
        }
        content.add(row.layer);
        return found;
    }

    void updatePinned(const std::vector<Place> &visible) {
        if (visible.empty()) return;
        const int section = lines[visible.front().index].section;
        if (section < 0) return;
        if (section != pinnedSection) {
            pinnedSection = section;
            if (!pinnedSurface) pinnedSurface = graphics.surface(int(wide), int(headerHeight));
            graphics.draw(pinnedSurface, [&](Painter &painter) { header(painter, titles[section]); });
            pinned.content(pinnedSurface);
        }
        float push = 0;
        for (const auto &place : visible)
            if (place.y > 0 && lines[place.index].header) {
                push = std::min(0.f, std::round(place.y) - headerHeight);
                break;
            }
        pinned.move(0, push);
    }

    Context context;
    Graphics &graphics;
    const float wide, cell;
    std::vector<Tile> tiles;
    std::vector<Line> lines;
    std::vector<std::wstring> titles;
    std::map<int, Row> rows;
    List list;
    ScrollBar bar;
    Layer head, content, front, pinned;
    Surface headSurface, backgroundSurface, pinnedSurface;
    Tween press, release;
    int total = 0, pressed = -1, released = -1, pinnedSection = -1;
};

}

std::unique_ptr<Scene> makeStickerGrid(Context context, const Script &script) { return std::make_unique<StickerGrid>(context, script); }
