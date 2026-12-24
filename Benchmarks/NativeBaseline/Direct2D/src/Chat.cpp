#include "Scene.h"
#include <set>

namespace {

constexpr float threadTop = 56, composerHeight = 48, bubbleWidth = 420, columnWidth = 396, headerHeight = 36, chipHeight = 26, chipSpacing = 5;

enum Style : int { Bold = 1, Code = 2, Link = 4, Spoiler = 8 };

struct Run {
    int start, length, style;
};

struct Reaction {
    std::wstring emoji;
    int count = 0;
    bool mine = false;
};

struct Message {
    int id = 0, hue = 0, size = 0;
    bool out = false, head = false, tail = false, edited = false, hasQuote = false, hasLink = false;
    float photoHeight = 0, progress = 0;
    std::wstring kind, sender, text, time, day, file, duration, quoteSender, quoteText, linkSite, linkTitle, linkText;
    int linkPhoto = 0, photos[4] = {};
    std::vector<float> peaks;
    std::vector<Reaction> reactions;
    std::vector<Run> runs;
    float height = -1;
    Tween resize;
};

struct Chip {
    float x = 0, y = 0, width = 0;
    Text emoji, count;
};

struct Laid {
    Text sender, quoteSender, quoteText, words, linkSite, linkTitle, linkText, meta, name, detail;
    std::vector<Chip> chips;
    float chipsWidth = 0, chipsHeight = 0, quoteWidth = 0, linkHeight = 0, middle = 0;
    float senderY = 0, quoteY = 0, middleY = 0, wordsY = 0, linkY = 0, footerY = 0, footer = 0, column = 0;
};

struct Bounce {
    double since = -10;
    int previous = 0, side = 1;
};

struct Row {
    Layer layer;
    Surface surface;
    Layer chips, ring, dust;
    Surface chipSurface, ringSurface, dustSurface;
    Sprite sticker;
    std::vector<D2D1_RECT_F> hidden;
    D2D1_RECT_F dustArea {};
    std::set<unsigned long long> waiting;
    std::vector<Bounce> bounces;
    Tween appear;
    bool chipsStale = false;
    int dustFrame = -1;
};

struct Line {
    int message;
    bool header;
};

int photoNumber(const std::wstring &name) { return name.empty() ? 0 : std::stoi(name.substr(name.find(L':') + 1)); }

std::wstring markdown(const std::wstring &source, std::vector<Run> &runs) {
    std::wstring made;
    size_t at = 0;
    const auto enclosed = [&](const std::wstring &mark, int style) {
        if (source.compare(at, mark.size(), mark) != 0) return false;
        const size_t end = source.find(mark, at + mark.size());
        if (end == std::wstring::npos) return false;
        runs.push_back({ int(made.size()), int(end - at - mark.size()), style });
        made += source.substr(at + mark.size(), end - at - mark.size());
        at = end + mark.size();
        return true;
    };
    while (at < source.size()) {
        const wchar_t letter = source[at];
        if (letter == L'*' && enclosed(L"**", Bold)) continue;
        if (letter == L'|' && enclosed(L"||", Spoiler)) continue;
        if (letter == L'`' && enclosed(L"`", Code)) continue;
        if (letter == L'[') {
            const size_t middle = source.find(L"](", at), end = middle == std::wstring::npos ? middle : source.find(L')', middle);
            if (end != std::wstring::npos) {
                runs.push_back({ int(made.size()), int(middle - at - 1), Link });
                made += source.substr(at + 1, middle - at - 1);
                at = end + 1;
                continue;
            }
        }
        made += letter;
        at++;
    }
    return made;
}

std::vector<Reaction> readReactions(const Json &items) {
    std::vector<Reaction> made;
    for (size_t i = 0; i < items.items.size() && i < 6; i++) made.push_back({ items.items[i][L"emoji"].string, items.items[i][L"count"].integer(), items.items[i][L"mine"].flag() });
    return made;
}

Message readMessage(const Json &fields) {
    Message m;
    m.id = fields[L"id"].integer();
    m.hue = fields[L"hue"].integer();
    m.size = fields[L"size"].integer();
    m.out = fields[L"out"].flag();
    m.head = fields[L"head"].flag();
    m.tail = fields[L"tail"].flag();
    m.edited = fields[L"edited"].flag();
    m.photoHeight = float(fields[L"height"].number);
    m.progress = float(fields[L"progress"].number);
    m.kind = fields[L"kind"].string;
    m.sender = fields[L"sender"].string;
    m.text = markdown(fields[L"text"].string, m.runs);
    m.time = fields[L"time"].string;
    m.day = fields[L"day"].string;
    m.file = fields[L"file"].string;
    m.duration = fields[L"duration"].string;
    const auto &quote = fields[L"quote"], &link = fields[L"link"];
    m.hasQuote = !quote.fields.empty();
    m.quoteSender = quote[L"sender"].string;
    m.quoteText = quote[L"text"].string;
    m.hasLink = !link.fields.empty();
    m.linkSite = link[L"site"].string;
    m.linkTitle = link[L"title"].string;
    m.linkText = link[L"text"].string;
    m.linkPhoto = photoNumber(link[L"photo"].string);
    const auto &photos = fields[L"photos"].items;
    for (size_t i = 0; i < 4 && i < photos.size(); i++) m.photos[i] = photoNumber(photos[i].string);
    for (const auto &peak : fields[L"peaks"].items) m.peaks.push_back(float(peak.number));
    m.reactions = readReactions(fields[L"reactions"]);
    return m;
}

struct Random {
    unsigned long long state;
    double next() {
        state += 0x9E3779B97F4A7C15ULL;
        unsigned long long z = state;
        z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
        z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
        return double((z ^ (z >> 31)) >> 11) / double(1ULL << 53);
    }
};

class Chat : public Scene {
public:
    Chat(Context context, const Script &script) : context(context), graphics(context.graphics), view(context.height - threadTop - composerHeight) {
        messages.reserve(script.count(L"messages") + 64);
        script.each(L"messages", [&](const Json &item) { append(readMessage(item)); });
        list.count = [this] { return int(lines.size()); };
        list.height = [this](int i) { return height(i); };
        list.view = view;

        Layer wallpaper = graphics.layer();
        wallpaperSurface = graphics.surface(int(context.width), int(context.height));
        graphics.draw(wallpaperSurface, [&](Painter &painter) { painter.stretch(context.pictures.wallpaper(), D2D1::RectF(0, 0, context.width, context.height)); });
        wallpaper.content(wallpaperSurface);
        graphics.root.add(wallpaper);
        content = graphics.layer();
        content.move(0, threadTop);
        content.clip(D2D1::RectF(0, 0, context.width, view));
        graphics.root.add(content);
        front = graphics.layer();
        front.move(0, threadTop);
        front.clip(D2D1::RectF(0, 0, context.width, view));
        graphics.root.add(front);
        front.add(pinned = graphics.layer());
        buildChrome();
        bar.attach(graphics, graphics.root, context.width, threadTop, view);
        list.toEnd();
    }

    void apply(const Step &step, double time) override {
        now = time;
        if (step.kind == Step::Kind::Wheel) {
            list.scrollBy(-step.dy);
            follows = list.atEnd();
        } else if (step.kind == Step::Kind::Insert) {
            append(readMessage(step.value));
            const int index = int(lines.size()) - 1;
            Message &message = messages.back();
            const float full = height(index);
            message.resize.set(0);
            message.resize.aim(full, time, 0.25f);
            fresh.insert(message.id);
        } else if (step.kind == Step::Kind::Patch && step.at < int(messages.size())) {
            patch(messages[step.at], readReactions(step.value[L"reactions"]), time);
        }
    }

    void arrived(const std::vector<unsigned long long> &keys) override {
        for (auto &[key, row] : rows) {
            bool redraw = false;
            for (auto found : keys) redraw = row.waiting.erase(found) || redraw;
            if (redraw) paint(lines[lineOf.at(key)], row);
        }
    }

    void update(double time) override {
        now = time;
        if (follows) list.toEnd();
        else list.settle();
        const auto visible = list.visible();
        std::set<long long> wanted;
        for (const auto &place : visible) wanted.insert(key(lines[place.index]));
        for (auto at = rows.begin(); at != rows.end();) {
            if (wanted.count(at->first)) {
                ++at;
                continue;
            }
            content.remove(at->second.layer);
            release(at->second);
            at = rows.erase(at);
        }
        for (const auto &place : visible) {
            const Line &line = lines[place.index];
            const long long id = key(line);
            auto [found, made] = rows.try_emplace(id);
            Row &row = found->second;
            if (made) {
                lineOf[id] = place.index;
                row.layer = graphics.layer();
                paint(line, row);
                content.add(row.layer);
                if (!line.header && fresh.erase(messages[line.message].id)) {
                    row.appear.set(0);
                    row.appear.aim(1, time, 0.25f);
                } else {
                    row.appear.set(1);
                }
            }
            row.layer.move(line.header ? 0 : rowLeft(messages[line.message], context.width), std::round(place.y));
            animate(line, row, time);
        }
        updatePinned(visible);
        bar.update(list, time);
        if (laid.size() > 256) {
            for (auto at = laid.begin(); at != laid.end();)
                at = rows.count(at->first) ? std::next(at) : laid.erase(at);
        }
    }

private:
    long long key(const Line &line) const { return line.header ? -static_cast<long long>(messages[line.message].id) : messages[line.message].id; }

    void append(Message message) {
        const bool newDay = messages.empty() || messages.back().day != message.day;
        messages.push_back(std::move(message));
        const int index = int(messages.size()) - 1;
        if (newDay) lines.push_back({ index, true });
        lines.push_back({ index, false });
    }

    Laid &layout(Message &m) {
        auto [found, made] = laid.try_emplace(m.id);
        if (made) measure(m, found->second);
        return found->second;
    }

    float height(int index) {
        const Line &line = lines[index];
        if (line.header) return headerHeight;
        Message &m = messages[line.message];
        if (m.resize.running(now)) return m.resize.value(now);
        if (m.height < 0) layout(m);
        return m.height;
    }

    void measure(Message &m, Laid &l) {
        const float metaRight = m.out ? 15.f : 0.f;
        float y = 0;
        const auto place = [&](float &at, float tall) {
            if (y > 0) y += 5;
            at = y;
            y += tall;
        };
        if (!m.out && m.head) {
            l.sender = Text::make(graphics, m.sender, { .size = 13, .weight = 600, .maxWidth = columnWidth });
            place(l.senderY, 16);
        }
        if (m.hasQuote) {
            l.quoteSender = Text::make(graphics, m.quoteSender, { .size = 12, .weight = 600, .maxWidth = columnWidth - 16 });
            l.quoteText = Text::make(graphics, m.quoteText, { .size = 12, .maxWidth = columnWidth - 16 });
            l.quoteWidth = std::min(columnWidth, 16 + std::max(l.quoteSender.width, l.quoteText.width));
            place(l.quoteY, 41);
        }
        if (m.kind == L"photo") l.middle = m.photoHeight;
        else if (m.kind == L"album") l.middle = 200.4f + 316.f / 3;
        else if (m.kind == L"voice") l.middle = 40;
        else if (m.kind == L"file") l.middle = 44;
        else if (m.kind == L"sticker") l.middle = 160;
        if (l.middle > 0) place(l.middleY, l.middle);
        if (m.kind == L"voice") l.detail = Text::make(graphics, m.duration, { .size = 11 });
        if (m.kind == L"file") {
            l.name = middleElided(graphics, m.file, { .size = 14, .weight = 500, .maxWidth = 342 });
            wchar_t amount[64];
            swprintf_s(amount, L"%.1f of %d MB", double(m.progress) * m.size, m.size);
            l.detail = Text::make(graphics, amount, { .size = 12 });
        }
        if (!m.text.empty()) {
            l.words = Text::make(graphics, m.text, { .size = 14, .maxWidth = columnWidth, .lines = 0 });
            style(m, l.words);
            DWRITE_TEXT_METRICS metrics {};
            l.words.layout->GetMetrics(&metrics);
            const float spacing = std::floor(l.words.lineHeight * 0.12f);
            l.words.width = std::ceil(metrics.widthIncludingTrailingWhitespace);
            l.words.height = metrics.lineCount * l.words.lineHeight + (metrics.lineCount - 1) * spacing;
            place(l.wordsY, l.words.height);
        }
        if (m.hasLink) {
            l.linkSite = Text::make(graphics, m.linkSite, { .size = 12, .weight = 600, .maxWidth = 244 });
            l.linkTitle = Text::make(graphics, m.linkTitle, { .size = 13, .weight = 500, .maxWidth = 244, .lines = 2 });
            l.linkText = Text::make(graphics, m.linkText, { .size = 12, .maxWidth = 244, .lines = 3 });
            l.linkHeight = std::max(64.f, 15 + 2 + l.linkTitle.height + 2 + l.linkText.height + 12);
            place(l.linkY, l.linkHeight);
        }
        l.meta = Text::make(graphics, m.edited ? L"edited  " + m.time : m.time, { .size = 11 });
        const float limit = columnWidth - metaRight - l.meta.width - 6;
        float x = 0, line = 0;
        for (const auto &reaction : m.reactions) {
            Chip chip;
            chip.emoji = Text::make(graphics, reaction.emoji, { .size = 14 });
            chip.count = Text::make(graphics, std::to_wstring(reaction.count), { .size = 12, .weight = 500 });
            chip.width = chip.emoji.width + chip.count.width + 20;
            if (x > 0 && x + chip.width > limit) x = 0, line += chipHeight + chipSpacing;
            chip.x = x;
            chip.y = line;
            x += chip.width + chipSpacing;
            l.chipsWidth = std::max(l.chipsWidth, chip.x + chip.width);
            l.chips.push_back(std::move(chip));
        }
        l.chipsHeight = l.chips.empty() ? 0 : line + chipHeight;
        l.footer = std::max(13.f, l.chipsHeight);
        place(l.footerY, l.footer);
        l.column = y;
        m.height = std::max(34.f, l.column + 16) + (m.head ? 8 : 2) + 2;
    }

    void style(const Message &m, Text &words) {
        for (const auto &run : m.runs) {
            const DWRITE_TEXT_RANGE range { UINT32(run.start), UINT32(run.length) };
            if (run.style & Bold) words.layout->SetFontWeight(DWRITE_FONT_WEIGHT_SEMI_BOLD, range);
            if (run.style & Code) {
                words.layout->SetFontFamilyName(L"Consolas", range);
                words.layout->SetFontSize(13, range);
            }
            if (run.style & Link) words.layout->SetDrawingEffect(graphics.brush(m.out ? theme::white : theme::accent), range);
            if (run.style & Spoiler) words.layout->SetDrawingEffect(graphics.brush(Color { 0, 0 }), range);
        }
    }

    void release(Row &row) {
        graphics.recycle(std::move(row.surface));
        graphics.recycle(std::move(row.chipSurface));
        graphics.recycle(std::move(row.ringSurface));
        graphics.recycle(std::move(row.dustSurface));
    }

    static float bubbleLeft(const Message &m, float width) { return m.out ? width - 12 - bubbleWidth : 54; }

    static float rowLeft(const Message &m, float width) { return m.out ? width - 12 - bubbleWidth - 8 : 0; }

    void paint(const Line &line, Row &row) {
        row.waiting.clear();
        if (line.header) {
            row.surface = graphics.surface(int(context.width), int(headerHeight));
            graphics.draw(row.surface, [&](Painter &painter) { dayPill(painter, messages[line.message].day); });
            row.layer.content(row.surface);
            return;
        }
        Message &m = messages[line.message];
        Laid &l = layout(m);
        const float left = rowLeft(m, context.width);
        const int width = int(m.out ? context.width - left : 54 + bubbleWidth + 8);
        const int tall = (int(std::ceil(m.height)) + 4 + 31) / 32 * 32;
        if (!row.surface || row.surface.height != tall || row.surface.width != width) {
            graphics.recycle(std::move(row.surface));
            row.surface = graphics.surface(width, tall);
            row.layer.content(row.surface);
        }
        const float shownHeight = m.resize.running(now) && !fresh.count(m.id) ? m.resize.value(now) : m.height;
        graphics.draw(row.surface, [&](Painter &painter) {
            painter.context->SetTransform(D2D1::Matrix3x2F::Translation(-left, 0) * transformOf(painter));
            bubble(painter, m, l, row, shownHeight);
        });
        attach(m, l, row, left);
    }

    static D2D1_MATRIX_3X2_F transformOf(Painter &painter) {
        D2D1_MATRIX_3X2_F found;
        painter.context->GetTransform(&found);
        return found;
    }

    void dayPill(Painter &painter, const std::wstring &day) {
        auto title = Text::make(graphics, day, { .size = 12, .weight = 600 });
        const float width = title.width + 20, x = std::round((context.width - width) / 2);
        painter.fill(D2D1::RectF(x, 6, x + width, 30), 12.f, Color { 0, 0.35f });
        title.draw(painter, x + 10, 6 + (24 - title.height) / 2, theme::white);
    }

    void photo(Painter &painter, Row &row, int number, int hue, D2D1_RECT_F area, Corners corners) {
        const int side = int(std::floor(std::max(area.right - area.left, area.bottom - area.top)));
        if (auto *found = context.pictures.photo(number, side)) {
            painter.picture(found, area, corners);
            return;
        }
        painter.fill(area, corners, hsl(float(hue % 360), 0.34f, 0.76f));
        row.waiting.insert(Pictures::key(number % Pictures::photos, side));
    }

    void bubble(Painter &painter, Message &m, Laid &l, Row &row, float tall) {
        const float inset = m.head ? 8.f : 2.f, x = bubbleLeft(m, context.width), bottom = tall - 2;
        const Color ink = m.out ? theme::white : theme::text, faint = m.out ? theme::white : theme::secondary, tint = m.out ? theme::white : theme::accent;
        if (!m.out && m.tail) drawAvatar(painter, 12, tall - 2 - 34, 34, m.sender, m.hue, false);
        if (m.kind != L"sticker") {
            const Corners corners { 18, 18, m.out && m.tail ? 4.f : 18.f, !m.out && m.tail ? 4.f : 18.f };
            for (int step = 3; step > 0; step--) {
                Corners wider { corners.topLeft + step, corners.topRight + step, corners.bottomRight + step, corners.bottomLeft + step };
                painter.fill(D2D1::RectF(x - step, inset + 1 - step, x + bubbleWidth + step, bottom + 1 + step), wider, Color { 0, 0.027f });
            }
            painter.fill(D2D1::RectF(x, inset, x + bubbleWidth, bottom), corners, m.out ? theme::accent : theme::card);
        }
        const float left = x + 12, top = inset + 8;
        if (!m.out && m.head) l.sender.draw(painter, left, top + l.senderY, hsl(float(m.hue), 0.65f, 0.45f));
        if (m.hasQuote) {
            const float at = top + l.quoteY;
            painter.fill(D2D1::RectF(left, at, left + l.quoteWidth, at + 41), 6.f, m.out ? Color { 0xffffff, 0.15f } : Color { theme::accent.rgb, 0.1f });
            painter.fill(D2D1::RectF(left, at, left + 3, at + 41), tint);
            l.quoteSender.draw(painter, left + 8, at + 4, tint);
            l.quoteText.draw(painter, left + 8, at + 21, faint);
        }
        const float middle = top + l.middleY;
        if (m.kind == L"photo") {
            photo(painter, row, m.photos[0], m.hue, D2D1::RectF(left, middle, left + 320, middle + m.photoHeight), { 14, 14, 14, 14 });
        } else if (m.kind == L"album") {
            const float side = 316.f / 3, under = middle + 200.4f;
            photo(painter, row, m.photos[0], m.hue, D2D1::RectF(left, middle, left + 320, middle + 198.4f), { 14, 14, 0, 0 });
            for (int i = 0; i < 3; i++) {
                const float cellX = left + i * (side + 2);
                photo(painter, row, m.photos[i + 1], m.hue + i * 20, D2D1::RectF(cellX, under, cellX + side, under + side), { 0, 0, i == 2 ? 14.f : 0.f, i == 0 ? 14.f : 0.f });
            }
            auto length = Text::make(graphics, L"0:" + std::to_wstring(10 + m.hue % 49), { .size = 11 });
            const float width = length.width + 12, badgeX = left + side * 2 + 2 - width - 5, badgeY = under + side - 18 - 5;
            painter.fill(D2D1::RectF(badgeX, badgeY, badgeX + width, badgeY + 18), 8.f, Color { 0, 0.53f });
            length.draw(painter, badgeX + 6, badgeY + (18 - length.height) / 2, theme::white);
        } else if (m.kind == L"voice") {
            painter.circle(left + 20, middle + 20, 20, m.out ? theme::white : theme::accent);
            painter.icon(D2D1::RectF(left + 13, middle + 13, left + 27, middle + 27));
            const int count = m.peaks.empty() ? 0 : std::max(1, std::min(int(m.peaks.size()), 45));
            for (int i = 0; i < count; i++) {
                const float peak = std::max(2.f, std::clamp(m.peaks[size_t(i) * m.peaks.size() / count], 0.f, 1.f) * 20), barX = left + 50 + i * 4;
                const bool passed = i < m.progress * count;
                const Color color = m.out ? Color { 0xffffff, passed ? 1.f : 0.5f } : Color { theme::accent.rgb, passed ? 1.f : 0.4f };
                painter.fill(D2D1::RectF(barX, middle + 22 - peak, barX + 2, middle + 22), color);
            }
            l.detail.draw(painter, left + 50, middle + 24, faint);
        } else if (m.kind == L"file") {
            painter.fill(D2D1::RectF(left, middle, left + 44, middle + 44), 10.f, hsl(float(m.hue), 0.6f, 0.55f));
            l.name.draw(painter, left + 54, middle + 4, ink);
            l.detail.draw(painter, left + 54, middle + 25, faint);
        }
        if (!m.text.empty()) l.words.draw(painter, left, top + l.wordsY, ink);
        if (m.hasLink) {
            const float at = top + l.linkY;
            painter.fill(D2D1::RectF(left, at, left + 3, at + l.linkHeight), tint);
            l.linkSite.draw(painter, left + 10, at + 6, tint);
            l.linkTitle.draw(painter, left + 10, at + 23, ink);
            l.linkText.draw(painter, left + 10, at + 25 + l.linkTitle.height, faint);
            photo(painter, row, m.linkPhoto, m.hue, D2D1::RectF(left + 262, at + 6, left + 314, at + 58), { 8, 8, 8, 8 });
        }
        const float footer = top + l.footerY, right = left + columnWidth;
        if (m.out) painter.icon(D2D1::RectF(right - 9, footer + l.footer / 2 - 4.5f, right, footer + l.footer / 2 + 4.5f), Color { 0xffffff, 0.6f });
        l.meta.draw(painter, right - (m.out ? 15 : 0) - l.meta.width, std::round(footer + (l.footer - l.meta.height) / 2), faint);
    }

    void attach(Message &m, Laid &l, Row &row, float origin) {
        const float inset = m.head ? 8.f : 2.f, x = bubbleLeft(m, context.width) - origin + 12, top = inset + 8;
        if (!l.chips.empty()) {
            const int width = int(std::ceil(l.chipsWidth)) + 16, tall = int(std::ceil(l.chipsHeight)) + 16;
            if (!row.chips) {
                row.chips = graphics.layer();
                row.layer.add(row.chips);
            }
            if (!row.chipSurface || row.chipSurface.width < width || row.chipSurface.height != tall) {
                graphics.recycle(std::move(row.chipSurface));
                row.chipSurface = graphics.surface((width + 63) / 64 * 64, tall);
                row.chips.content(row.chipSurface);
            }
            row.chips.move(x - 8, top + l.footerY - 8);
            row.chips.opacity(1);
            row.chipsStale = true;
        } else if (row.chips) {
            row.chips.opacity(0);
        }
        if (m.kind == L"sticker" && !row.sticker.layer) {
            row.sticker.layer = graphics.layer();
            row.sticker.layer.move(x, top + l.middleY);
            row.layer.add(row.sticker.layer);
        }
        if (m.kind == L"file" && !row.ring) {
            row.ring = graphics.layer();
            row.ringSurface = graphics.surface(34, 35);
            graphics.draw(row.ringSurface, [&](Painter &painter) { ring(painter, m.progress); });
            row.ring.content(row.ringSurface);
            row.ring.move(x + 5, top + l.middleY + 4.5f);
            row.layer.add(row.ring);
        }
        if (!m.text.empty() && !row.dust) {
            std::vector<D2D1_RECT_F> hidden;
            for (const auto &run : m.runs)
                if (run.style & Spoiler)
                    for (const auto &area : l.words.rects(run.start, run.length)) hidden.push_back(area);
            if (hidden.empty()) return;
            row.hidden = std::move(hidden);
            row.dustArea = row.hidden.front();
            for (const auto &area : row.hidden) {
                row.dustArea.left = std::min(row.dustArea.left, area.left);
                row.dustArea.top = std::min(row.dustArea.top, area.top);
                row.dustArea.right = std::max(row.dustArea.right, area.right);
                row.dustArea.bottom = std::max(row.dustArea.bottom, area.bottom);
            }
            row.dust = graphics.layer();
            row.dustSurface = graphics.surface(int(std::ceil(row.dustArea.right - row.dustArea.left)) + 2, int(std::ceil(row.dustArea.bottom - row.dustArea.top)) + 2);
            row.dust.content(row.dustSurface);
            row.dust.move(std::floor(x + row.dustArea.left), std::floor(top + l.wordsY + row.dustArea.top));
            row.layer.add(row.dust);
        }
    }

    void ring(Painter &painter, float progress) {
        const D2D1_POINT_2F center { 17, 17.5f };
        const float radius = 14, turn = 6.2831853f * std::clamp(progress, 0.05f, 1.f) / 40;
        for (int step = 0; step < 40; step++) {
            const float from = step * turn - 1.5707963f, to = from + turn;
            painter.context->DrawLine({ center.x + std::cos(from) * radius, center.y + std::sin(from) * radius }, { center.x + std::cos(to) * radius, center.y + std::sin(to) * radius },
                                      painter.brush(theme::white), 2);
        }
        painter.context->DrawLine({ center.x - 5, center.y - 5 }, { center.x + 5, center.y + 5 }, painter.brush(theme::white), 1.5f);
        painter.context->DrawLine({ center.x + 5, center.y - 5 }, { center.x - 5, center.y + 5 }, painter.brush(theme::white), 1.5f);
    }

    void paintChips(Message &m, Laid &l, Row &row, double time) {
        graphics.draw(row.chipSurface, [&](Painter &painter) {
            const auto base = transformOf(painter);
            for (size_t i = 0; i < l.chips.size(); i++) {
                const Chip &chip = l.chips[i];
                const Reaction &reaction = m.reactions[i];
                const float x = 8 + chip.x, y = 8 + chip.y;
                painter.fill(D2D1::RectF(x, y, x + chip.width, y + chipHeight), 13.f, reaction.mine ? theme::accent : Color { theme::accent.rgb, 0.14f });
                const Bounce bounce = i < row.bounces.size() ? row.bounces[i] : Bounce {};
                const double since = time - bounce.since;
                float scale = 1, turn = 0;
                if (since >= 0 && since < 0.45) {
                    const int part = std::min(2, int(since / 0.15));
                    const float share = float((since - part * 0.15) / 0.15);
                    const float scales[] = { 1, 1.5f, 0.9f, 1 }, turns[] = { 0, -14, 10, 0 };
                    scale = scales[part] + (scales[part + 1] - scales[part]) * share;
                    turn = turns[part] + (turns[part + 1] - turns[part]) * share;
                }
                const float emojiX = x + 8, emojiY = std::round(y + (chipHeight - chip.emoji.height) / 2);
                const D2D1_POINT_2F middle { emojiX + chip.emoji.width / 2, emojiY + chip.emoji.height / 2 };
                painter.context->SetTransform(D2D1::Matrix3x2F::Scale(scale, scale, middle) * D2D1::Matrix3x2F::Rotation(turn, middle) * base);
                chip.emoji.draw(painter, emojiX, emojiY, theme::text);
                painter.context->SetTransform(base);
                const float push = since >= 0 && since < 0.2 ? float(1 - (1 - since / 0.2) * (1 - since / 0.2)) : 1;
                const float countX = emojiX + chip.emoji.width + 4, countY = std::round(y + (chipHeight - chip.count.height) / 2), tall = chip.count.height;
                const Color color = reaction.mine ? theme::white : theme::accent;
                chip.count.draw(painter, countX, countY + bounce.side * tall * (1 - push), Color { color.rgb, push });
                if (push < 1) {
                    auto old = Text::make(graphics, std::to_wstring(bounce.previous), { .size = 12, .weight = 500 });
                    old.draw(painter, countX, countY - bounce.side * tall * push, Color { color.rgb, 1 - push });
                }
            }
        });
    }

    void paintDust(Message &m, Row &row, double time) {
        graphics.draw(row.dustSurface, [&](Painter &painter) {
            constexpr double density = 0.35, most = 6000, side = 10.0 / 9, reach = 10;
            double total = 0;
            std::vector<D2D1_RECT_F> inner;
            for (auto area : row.hidden) {
                area.left += 2 - row.dustArea.left, area.right -= 2 + row.dustArea.left, area.top += 2 - row.dustArea.top, area.bottom -= 2 + row.dustArea.top;
                if (area.right <= area.left || area.bottom <= area.top) continue;
                inner.push_back(area);
                total += double(area.right - area.left) * (area.bottom - area.top);
            }
            const double rate = std::min(density, most / std::max(1.0, total)), clock = time + 1;
            const Color color = m.out ? theme::white : theme::text;
            for (size_t index = 0; index < inner.size(); index++) {
                const auto &area = inner[index];
                const double width = area.right - area.left, tall = area.bottom - area.top, births = width * tall * rate;
                for (long long number = static_cast<long long>(std::floor((clock - 1) * births)) + 1; number <= static_cast<long long>(std::floor(clock * births)); number++) {
                    Random random { static_cast<unsigned long long>(index + 1) * 0x9E3779B97F4A7C15ULL ^ static_cast<unsigned long long>(number) * 0xD1B54A32D192ED03ULL };
                    const double age = clock - number / births;
                    const double x = area.left + random.next() * width, y = area.top + random.next() * tall;
                    const double angle = random.next() * 6.283185307179586, travel = (random.next() * 2 - 1) * reach * age;
                    const double glow = age < 0.25 ? 0 : age < 0.5 ? (age - 0.25) * 4 : 1 - (age - 0.5) * 4;
                    const double alpha = std::min(1.0, random.next() + 0.5 + glow);
                    const float speckX = float(x + std::cos(angle) * travel - side / 2), speckY = float(y + std::sin(angle) * travel - side / 2);
                    if (alpha <= 0 || speckX < area.left - 2 || speckY < area.top - 2 || speckX + side > area.right + 2 || speckY + side > area.bottom + 2) continue;
                    painter.fill(D2D1::RectF(speckX, speckY, speckX + float(side), speckY + float(side)), Color { color.rgb, float(std::round(alpha * 10) / 10) });
                }
            }
        });
    }

    void animate(const Line &line, Row &row, double time) {
        const float appear = row.appear.value(time);
        row.layer.opacity(appear);
        const float scale = 0.9f + 0.1f * appear;
        if (line.header) return;
        Message &m = messages[line.message];
        if (row.appear.duration > 0 && time <= row.appear.start + row.appear.duration + 0.02) {
            row.layer.transform(D2D1::Matrix3x2F::Scale(scale, scale, { float(row.surface.width) / 2, m.height / 2 }));
        }
        if (m.resize.duration > 0 && !fresh.count(m.id) && row.appear.duration == 0 && time <= m.resize.start + m.resize.duration + 0.02) paint(line, row);
        Laid &l = layout(m);
        if (row.chips && !l.chips.empty()) {
            bool moving = false;
            for (const auto &bounce : row.bounces) moving = moving || time - bounce.since < 0.46;
            if (moving || row.chipsStale) paintChips(m, l, row, time);
            row.chipsStale = moving;
        }
        const int shown = int(std::floor(time * 120 + 0.5)) / 2;
        if (row.sticker.layer) row.sticker.place(context.pictures, m.hue % Pictures::stickers, (shown + m.hue) % Pictures::frames, 160, 1);
        if (row.ring) row.ring.transform(D2D1::Matrix3x2F::Rotation(float(std::fmod(time / 2, 1.0) * 360), { 17, 17.5f }));
        if (row.dust && int(time * 30) != row.dustFrame) {
            row.dustFrame = int(time * 30);
            paintDust(m, row, time);
        }
    }

    void patch(Message &m, std::vector<Reaction> next, double time) {
        const std::vector<Reaction> before = std::move(m.reactions);
        m.reactions = std::move(next);
        const float old = m.height;
        laid.erase(m.id);
        const auto found = rows.find(m.id);
        if (found == rows.end()) {
            m.height = -1;
            return;
        }
        Row &row = found->second;
        layout(m);
        row.bounces.resize(m.reactions.size());
        for (size_t i = 0; i < m.reactions.size() && i < before.size(); i++) {
            const int was = before[i].count, is = m.reactions[i].count;
            if (was > 0 && is > 0 && was != is) row.bounces[i] = { time, was, is > was ? -1 : 1 };
        }
        if (old > 0 && old != m.height) m.resize.from = old, m.resize.to = m.height, m.resize.start = time, m.resize.duration = 0.25f;
        paint({ int(&m - messages.data()), false }, row);
    }

    void updatePinned(const std::vector<Place> &visible) {
        if (visible.empty()) return;
        const std::wstring &day = messages[lines[visible.front().index].message].day;
        if (day != pinnedDay) {
            pinnedDay = day;
            if (!pinnedSurface) pinnedSurface = graphics.surface(int(context.width), int(headerHeight));
            graphics.draw(pinnedSurface, [&](Painter &painter) { dayPill(painter, day); });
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

    void buildChrome() {
        const float width = context.width;
        Layer header = graphics.layer();
        headerSurface = graphics.surface(int(width), int(threadTop));
        graphics.draw(headerSurface, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, width, threadTop), theme::background);
            painter.icon(D2D1::RectF(14, 19, 26, 37));
            for (int i = 0; i < 3; i++) painter.icon(D2D1::RectF(width - 32 - i * 28, 19, width - 14 - i * 28, 37));
            drawAvatar(painter, 36, 10, 36, L"Weekend plans", 210, true);
            Text::make(graphics, L"Weekend plans", { .size = 15, .weight = 600 }).draw(painter, 82, 10, theme::text);
            Text::make(graphics, L"online", { .size = 12 }).draw(painter, 82, 30, theme::secondary);
        });
        header.content(headerSurface);
        graphics.root.add(header);
        Layer composer = graphics.layer();
        composer.move(0, context.height - composerHeight);
        composerSurface = graphics.surface(int(width), int(composerHeight));
        graphics.draw(composerSurface, [&](Painter &painter) {
            painter.fill(D2D1::RectF(0, 0, width, composerHeight), theme::background);
            for (float x : { 14.f, width - 64, width - 34 }) painter.icon(D2D1::RectF(x, 14, x + 20, 34));
            auto text = Text::make(graphics, L"Message", { .size = 14 });
            text.draw(painter, 44, (composerHeight - text.height) / 2, theme::secondary);
        });
        composer.content(composerSurface);
        graphics.root.add(composer);
    }

    Context context;
    Graphics &graphics;
    const float view;
    std::vector<Message> messages;
    std::vector<Line> lines;
    std::map<long long, Laid> laid;
    std::map<long long, Row> rows;
    std::map<long long, int> lineOf;
    std::set<int> fresh;
    List list;
    ScrollBar bar;
    Layer content, front, pinned;
    Surface wallpaperSurface, headerSurface, composerSurface, pinnedSurface;
    std::wstring pinnedDay;
    double now = -10;
    bool follows = true;
};

}

std::unique_ptr<Scene> makeChat(Context context, const Script &script) { return std::make_unique<Chat>(context, script); }
