#include "Scene.h"
#include <set>
#include <unordered_map>

namespace {

constexpr int columns = 10;
constexpr float headerHeight = 36, headerPitch = 38, barHeight = 48, margin = 12, sigma = 24, saturation = 1.8f;

struct Tile {
    int id = 0, hue = 0, photo = 0;
    bool video = false;
    std::wstring duration;
};

struct Line {
    int section = -1, first = 0, count = 0;
    bool header = false;
};

struct Overlay {
    Layer layer, mirror;
    Tween shown;
};

struct Row {
    Layer layer, mirror;
    Surface surface;
    std::map<int, Overlay> overlays;
    std::set<unsigned long long> waiting;
};

class MediaGrid : public Scene {
public:
    MediaGrid(Context context, const Script &script) : context(context), graphics(context.graphics), cell((context.width - (columns - 1) * 2) / columns) {
        int section = -1;
        script.each(L"items", [&](const Json &item) {
            if (item[L"header"].flag()) {
                section = int(titles.size());
                titles.push_back(item[L"title"].string);
                lines.push_back({ section, 0, 0, true });
                return;
            }
            if (lines.empty() || lines.back().header || lines.back().count == columns) lines.push_back({ section, int(tiles.size()), 0, false });
            lines.back().count++;
            const auto &photo = item[L"photo"].string;
            tiles.push_back({ item[L"id"].integer(), item[L"hue"].integer(), photo.empty() ? 0 : std::stoi(photo.substr(photo.find(L':') + 1)), item[L"video"].flag(), item[L"duration"].string });
            places[tiles.back().id] = { int(lines.size()) - 1, lines.back().count - 1 };
        });
        list.count = [this] { return int(lines.size()); };
        list.height = [this](int i) { return lines[i].header ? headerPitch : std::round(cell + 2); };
        list.view = context.height;

        content = graphics.layer();
        content.clip(D2D1::RectF(0, 0, context.width, context.height));
        graphics.root.add(content);
        pinned = graphics.layer();
        graphics.root.add(pinned);
        buildBar();
        bar.attach(graphics, graphics.root, context.width, 0, context.height);

        const int side = int(std::ceil(cell));
        selection = graphics.surface(side, side);
        graphics.draw(selection, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, cell, cell), Color { 0, 0.25f });
            const float x = cell - 6 - 11, y = 6 + 11;
            painter.circle(x, y, 11, theme::accent);
            painter.context->DrawEllipse(D2D1::Ellipse({ x, y }, 10.25f, 10.25f), painter.brush(theme::white), 1.5f);
            painter.check(D2D1::RectF(x - 5, y - 5, x + 5, y + 5), theme::white);
        });
    }

    void apply(const Step &step, double time) override {
        if (step.kind == Step::Kind::Wheel) {
            list.scrollBy(-step.dy);
        } else if (step.slot == L"picked") {
            std::set<int> next;
            for (const auto &id : step.value.items) next.insert(id.integer());
            for (auto &[index, row] : rows) {
                const auto &line = lines[index];
                if (line.header) continue;
                for (int column = 0; column < line.count; column++) {
                    const int id = tiles[line.first + column].id;
                    if (next.count(id) && !picked.count(id)) select(row, column, time, true);
                    if (!next.count(id) && picked.count(id)) select(row, column, time, false);
                }
            }
            picked = std::move(next);
        }
    }

    void arrived(const std::vector<unsigned long long> &keys) override {
        for (auto &[index, row] : rows) {
            bool redraw = false;
            for (auto key : keys) redraw = row.waiting.erase(key) || redraw;
            if (redraw) paint(index, row);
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
            mirrored.remove(at->second.mirror);
            graphics.recycle(std::move(at->second.surface));
            at = rows.erase(at);
        }
        for (const auto &place : visible) {
            auto found = rows.find(place.index);
            if (found == rows.end()) found = create(place.index);
            Row &row = found->second;
            const float y = std::round(place.y);
            row.layer.move(0, y);
            row.mirror.move(0, y);
            for (auto at = row.overlays.begin(); at != row.overlays.end();) {
                Overlay &overlay = at->second;
                const float opacity = overlay.shown.value(time);
                overlay.layer.opacity(opacity);
                overlay.mirror.opacity(opacity);
                if (opacity <= 0 && overlay.shown.to == 0) {
                    row.layer.remove(overlay.layer);
                    row.mirror.remove(overlay.mirror);
                    at = row.overlays.erase(at);
                } else {
                    ++at;
                }
            }
        }
        updatePinned(visible);
        updateText(time);
        bar.update(list, time);
    }

private:
    std::map<int, Row>::iterator create(int index) {
        const auto &line = lines[index];
        auto [found, made] = rows.try_emplace(index);
        Row &row = found->second;
        row.layer = graphics.layer();
        row.mirror = graphics.layer();
        row.surface = graphics.surface(int(context.width), line.header ? int(headerPitch) : int(std::ceil(cell + 2)));
        row.layer.content(row.surface);
        row.mirror.content(row.surface);
        paint(index, row);
        content.add(row.layer);
        mirrored.add(row.mirror);
        for (int column = 0; column < line.count; column++)
            if (picked.count(tiles[line.first + column].id)) select(row, column, -10, true);
        return found;
    }

    void select(Row &row, int column, double time, bool on) {
        auto found = row.overlays.find(column);
        if (found == row.overlays.end()) {
            if (!on) return;
            found = row.overlays.try_emplace(column).first;
            Overlay &overlay = found->second;
            overlay.layer = graphics.layer();
            overlay.mirror = graphics.layer();
            for (Layer *layer : { &overlay.layer, &overlay.mirror }) {
                layer->content(selection);
                layer->move(std::round(column * (cell + 2)), 0);
            }
            overlay.layer.opacity(0);
            overlay.mirror.opacity(0);
            row.layer.add(overlay.layer);
            row.mirror.add(overlay.mirror);
        }
        found->second.shown.aim(on ? 1.f : 0.f, time, 0.15f);
    }

    void header(Painter &painter, const std::wstring &title) {
        painter.fill(D2D1::RectF(0, 0, context.width, headerHeight), Color { theme::background.rgb, 0.94f });
        auto text = Text::make(graphics, title, { .size = 14, .weight = 600 });
        text.draw(painter, 12, (headerHeight - text.height) / 2, theme::text);
    }

    void paint(int index, Row &row) {
        const auto &line = lines[index];
        row.waiting.clear();
        graphics.draw(row.surface, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, context.width, float(row.surface.height)), theme::background);
            if (line.header) return header(painter, titles[line.section]);
            const int side = int(std::floor(cell));
            for (int column = 0; column < line.count; column++) {
                const Tile &tile = tiles[line.first + column];
                const float x = column * (cell + 2);
                const auto area = D2D1::RectF(x, 0, x + cell, cell);
                if (auto *photo = context.pictures.photo(tile.photo, side)) {
                    painter.picture(photo, area);
                } else {
                    painter.fill(area, hsl(float(tile.hue), 0.34f, 0.76f));
                    row.waiting.insert(Pictures::key(tile.photo % Pictures::photos, side));
                }
                if (!tile.video) continue;
                auto duration = Text::make(graphics, tile.duration, { .size = 11, .weight = 500 });
                const float width = 12 + duration.width + 10, left = x + cell - 5 - width, top = cell - 5 - 19;
                painter.fill(D2D1::RectF(left, top, left + width, top + 19), 8.f, Color { 0, 0.5f });
                painter.icon(D2D1::RectF(left + 6, top + 5, left + 13, top + 13));
                duration.draw(painter, left + 16, top + (19 - duration.height) / 2, theme::white);
            }
        });
    }

    void updatePinned(const std::vector<Place> &visible) {
        if (visible.empty()) return;
        const int section = lines[visible.front().index].section;
        if (section < 0) return;
        if (section != pinnedSection) {
            pinnedSection = section;
            if (!pinnedSurface) pinnedSurface = graphics.surface(int(context.width), int(headerHeight));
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

    void buildBar() {
        const float top = context.height - margin - barHeight, width = context.width - 2 * margin;
        frame = graphics.layer();
        frame.move(margin, top);
        ComPtr<IDCompositionRectangleClip> rounded;
        check(graphics.composition->CreateRectangleClip(&rounded), "CreateRectangleClip");
        rounded->SetLeft(0.f);
        rounded->SetTop(0.f);
        rounded->SetRight(width);
        rounded->SetBottom(barHeight);
        rounded->SetTopLeftRadiusX(24.f);
        rounded->SetTopLeftRadiusY(24.f);
        rounded->SetTopRightRadiusX(24.f);
        rounded->SetTopRightRadiusY(24.f);
        rounded->SetBottomLeftRadiusX(24.f);
        rounded->SetBottomLeftRadiusY(24.f);
        rounded->SetBottomRightRadiusX(24.f);
        rounded->SetBottomRightRadiusY(24.f);
        check(frame.visual->SetClip(rounded.Get()), "SetClip");
        graphics.root.add(frame);

        Layer blurred = graphics.layer();
        blurred.move(-margin, -top);
        frame.add(blurred);
        const float reach = sigma * 3;
        blurred.clip(D2D1::RectF(0, top - reach, context.width, context.height));
        Layer paper = graphics.layer();
        paperSurface = graphics.surface(int(context.width), int(barHeight + margin + reach));
        graphics.draw(paperSurface, [&](Painter &painter) { painter.fill(D2D1::RectF(0, 0, context.width, barHeight + margin + reach), theme::background); });
        paper.content(paperSurface);
        paper.move(0, context.height - float(paperSurface.height));
        blurred.add(paper);
        mirrored = graphics.layer();
        blurred.add(mirrored);
        holder = blurred;

        ComPtr<IDCompositionDevice3> effects;
        check(graphics.composition.As(&effects), "IDCompositionDevice3");
        ComPtr<IDCompositionGaussianBlurEffect> blur;
        check(effects->CreateGaussianBlurEffect(&blur), "CreateGaussianBlurEffect");
        blur->SetStandardDeviation(sigma);
        blur->SetBorderMode(D2D1_BORDER_MODE_HARD);
        ComPtr<IDCompositionColorMatrixEffect> vivid;
        check(effects->CreateColorMatrixEffect(&vivid), "CreateColorMatrixEffect");
        const float r = 0.2126f * (1 - saturation), g = 0.7152f * (1 - saturation), b = 0.0722f * (1 - saturation);
        const D2D1_MATRIX_5X4_F matrix = D2D1::Matrix5x4F(r + saturation, r, r, 0, g, g + saturation, g, 0, b, b, b + saturation, 0, 0, 0, 0, 1, 0, 0, 0, 0);
        check(vivid->SetMatrix(matrix), "SetMatrix");
        check(vivid->SetInput(0, blur.Get(), 0), "SetInput");
        check(holder.visual->SetEffect(vivid.Get()), "SetEffect");

        Layer tint = graphics.layer();
        tintSurface = graphics.surface(int(width), int(barHeight));
        graphics.draw(tintSurface, [&](Painter &painter) { painter.fill(D2D1::RectF(0, 0, width, barHeight), Color { 0xffffff, 0.9f }); });
        tint.content(tintSurface);
        frame.add(tint);

        Layer share = graphics.layer();
        auto label = Text::make(graphics, L"Share", { .size = 13 });
        shareSurface = graphics.surface(int(label.width) + 2, int(barHeight));
        graphics.draw(shareSurface, [&](Painter &painter) { label.draw(painter, 0, (barHeight - label.height) / 2, theme::accent); });
        share.content(shareSurface);
        share.move(std::round(width - 18 - label.width), 0);
        frame.add(share);
        for (auto &counter : counters) {
            counter.layer = graphics.layer();
            counter.layer.move(18, 0);
            counter.layer.opacity(0);
            counter.shown.set(0);
            frame.add(counter.layer);
        }
    }

    void updateText(double time) {
        const int count = int(picked.size());
        if (count != counted) {
            counted = count;
            const int next = (turn + 1) % 2;
            auto &counter = counters[next];
            if (!counter.surface) counter.surface = graphics.surface(160, int(barHeight));
            auto text = Text::make(graphics, std::to_wstring(count) + L" selected", { .size = 14, .weight = 500 });
            graphics.draw(counter.surface, [&](Painter &painter) { text.draw(painter, 0, (barHeight - text.height) / 2, theme::text); });
            counter.layer.content(counter.surface);
            counters[turn].shown.aim(0, time, 0.22f);
            counter.shown.aim(1, time, 0.22f);
            turn = next;
        }
        for (auto &counter : counters) counter.layer.opacity(counter.shown.value(time));
    }

    struct Counter {
        Layer layer;
        Surface surface;
        Tween shown;
    };

    Context context;
    Graphics &graphics;
    const float cell;
    std::vector<Tile> tiles;
    std::vector<Line> lines;
    std::vector<std::wstring> titles;
    std::unordered_map<int, std::pair<int, int>> places;
    std::set<int> picked;
    std::map<int, Row> rows;
    List list;
    ScrollBar bar;
    Layer content, pinned, frame, holder, mirrored;
    Surface selection, pinnedSurface, paperSurface, shareSurface, tintSurface;
    Counter counters[2];
    int pinnedSection = -1, counted = -1, turn = 0;
};

}

std::unique_ptr<Scene> makeMediaGrid(Context context, const Script &script) { return std::make_unique<MediaGrid>(context, script); }
