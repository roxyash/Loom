#include "Scene.h"
#include <set>
#include <unordered_map>

namespace {

constexpr float listTop = 132, headerHeight = 27, textLeft = 64;

std::wstring lower(std::wstring text) {
    CharLowerBuffW(text.data(), DWORD(text.size()));
    return text;
}

struct Item {
    int id = 0, hue = 0;
    bool online = false;
    std::wstring name, text, time, lowerName, lowerText;
};

struct Laid {
    Text title, body, time;
};

enum class Kind : long long { Header = 0, Chat = 1, Message = 2 };

struct Line {
    Kind kind;
    int index;
    long long key;
};

struct Row {
    Layer layer;
    Surface surface;
};

struct Card {
    Layer layer;
    Surface surface;
    Tween x, pop;
    bool leaving = false;
    float scale = 1;
};

class Search : public Scene {
public:
    Search(Context context, const Script &script) : context(context), graphics(context.graphics) {
        script.each(L"chats", [&](const Json &item) {
            chats.push_back({ item[L"id"].integer(), item[L"hue"].integer(), item[L"online"].flag(), item[L"title"].string, item[L"text"].string, L"", lower(item[L"title"].string),
                              lower(item[L"text"].string) });
        });
        script.each(L"messages", [&](const Json &item) {
            messages.push_back({ item[L"id"].integer(), item[L"hue"].integer(), false, item[L"sender"].string, item[L"text"].string, item[L"time"].string, L"", lower(item[L"text"].string) });
        });
        list.count = [this] { return int(lines.size()); };
        list.height = [this](int i) { return height(lines[i]); };
        list.view = context.height - listTop;

        Layer paper = graphics.layer();
        paperSurface = graphics.surface(int(context.width), int(context.height));
        graphics.draw(paperSurface, [&](Painter &painter) { painter.fill(D2D1::RectF(0, 0, context.width, context.height), theme::background); });
        paper.content(paperSurface);
        graphics.root.add(paper);
        head = graphics.layer();
        headSurface = graphics.surface(int(context.width), 50);
        head.content(headSurface);
        graphics.root.add(head);
        strip = graphics.layer();
        strip.move(0, 50);
        strip.clip(D2D1::RectF(0, 0, context.width, 82));
        graphics.root.add(strip);
        content = graphics.layer();
        content.move(0, listTop);
        content.clip(D2D1::RectF(0, 0, context.width, context.height - listTop));
        graphics.root.add(content);
        front = graphics.layer();
        front.move(0, listTop);
        front.clip(D2D1::RectF(0, 0, context.width, context.height - listTop));
        graphics.root.add(front);
        front.add(pinned = graphics.layer());
        bar.attach(graphics, graphics.root, context.width, listTop, context.height - listTop);
        filter(L"", -10);
    }

    void apply(const Step &step, double time) override {
        if (step.kind == Step::Kind::Wheel) list.scrollBy(-step.dy);
        else if (step.slot == L"query") filter(step.value.string, time);
    }

    void update(double time) override {
        list.settle();
        const auto visible = list.visible();
        std::set<long long> wanted;
        for (const auto &place : visible) wanted.insert(lines[place.index].key);
        for (auto at = rows.begin(); at != rows.end();) {
            if (wanted.count(at->first)) {
                ++at;
                continue;
            }
            content.remove(at->second.layer);
            graphics.recycle(std::move(at->second.surface));
            at = rows.erase(at);
        }
        for (const auto &place : visible) {
            const Line &line = lines[place.index];
            auto [found, made] = rows.try_emplace(line.key);
            Row &row = found->second;
            if (made) {
                row.layer = graphics.layer();
                row.surface = graphics.surface(int(context.width), int(std::ceil(height(line))));
                paint(line, row);
                row.layer.content(row.surface);
                content.add(row.layer);
            } else if (stale) {
                paint(line, row);
            }
            row.layer.move(0, std::round(place.y));
        }
        stale = false;
        updatePinned(visible);
        updateStrip(time);
        bar.update(list, time);
    }

private:
    static void highlight(Text &text, const std::wstring &lowered, const std::wstring &query, ID2D1Brush *accent) {
        text.layout->SetDrawingEffect(nullptr, { 0, UINT32(lowered.size()) });
        const size_t at = query.empty() ? std::wstring::npos : lowered.find(query);
        if (at != std::wstring::npos) text.layout->SetDrawingEffect(accent, { UINT32(at), UINT32(query.size()) });
    }

    Laid &layout(const Line &line) {
        auto [found, made] = laid.try_emplace(line.key);
        if (!made) return found->second;
        const bool isChat = line.kind == Kind::Chat;
        const Item &item = isChat ? chats[line.index] : messages[line.index];
        const float width = context.width - 78;
        found->second.title = Text::make(graphics, item.name, { .size = 14, .weight = 500, .maxWidth = width });
        found->second.body = Text::make(graphics, item.text, { .size = isChat ? 12.f : 13.f, .maxWidth = width, .lines = isChat ? 1 : 3 });
        if (!isChat) found->second.time = Text::make(graphics, item.time, { .size = 12 });
        return found->second;
    }

    float height(const Line &line) {
        if (line.kind == Kind::Header) return headerHeight;
        if (line.kind == Kind::Chat) return 54;
        const Laid &made = layout(line);
        return std::max(40.f, made.title.height + 2 + made.body.height) + 16;
    }

    void header(Painter &painter, int which) {
        painter.fill(D2D1::RectF(0, 0, context.width, headerHeight), theme::surface);
        auto title = Text::make(graphics, which == 0 ? L"CHATS" : L"MESSAGES", { .size = 12, .weight = 600 });
        title.draw(painter, 14, (headerHeight - title.height) / 2, theme::secondary);
    }

    void paint(const Line &line, Row &row) {
        graphics.draw(row.surface, [&](Painter &painter) {
            if (line.kind == Kind::Header) return header(painter, line.index);
            const bool isChat = line.kind == Kind::Chat;
            const Item &item = isChat ? chats[line.index] : messages[line.index];
            Laid &made = layout(line);
            auto *accent = painter.brush(theme::accent);
            const float inset = isChat ? 7.f : 8.f;
            const float titleY = isChat ? inset + std::floor((40 - made.title.height - 2 - made.body.height) / 2) : inset;
            const float bodyY = titleY + made.title.height + 2;
            drawAvatar(painter, 14, inset, 40, item.name, item.hue, false);
            const auto matched = [&](Text &text, const std::wstring &lowered, float y) {
                highlight(text, lowered, query, accent);
                const size_t at = query.empty() ? std::wstring::npos : lowered.find(query);
                if (at == std::wstring::npos) return;
                for (auto area : text.rects(int(at), int(query.size()))) {
                    painter.fill(D2D1::RectF(textLeft + area.left, y + area.top, textLeft + area.right, y + area.bottom), Color { theme::accent.rgb, 0.15f });
                }
            };
            if (isChat) matched(made.title, item.lowerName, titleY);
            matched(made.body, item.lowerText, bodyY);
            made.title.draw(painter, textLeft, titleY, theme::text);
            made.body.draw(painter, textLeft, bodyY, theme::secondary);
            if (!isChat) made.time.draw(painter, context.width - 14 - made.time.width, inset + 1, theme::secondary);
        });
    }

    void filter(const std::wstring &text, double time) {
        std::wstring next = lower(text);
        const size_t from = next.find_first_not_of(L" \t\n"), to = next.find_last_not_of(L" \t\n");
        next = from == std::wstring::npos ? L"" : next.substr(from, to - from + 1);
        std::vector<std::pair<long long, float>> seen;
        for (const auto &place : list.visible())
            if (place.index < int(lines.size()) && (lines[place.index].kind != Kind::Header || place.y >= 0)) seen.emplace_back(lines[place.index].key, place.y);
        query = next;
        std::vector<int> foundChats, foundMessages;
        for (int i = 0; i < int(chats.size()); i++)
            if (query.empty() || chats[i].lowerName.find(query) != std::wstring::npos || chats[i].lowerText.find(query) != std::wstring::npos) foundChats.push_back(i);
        for (int i = 0; i < int(messages.size()); i++)
            if (query.empty() || messages[i].lowerText.find(query) != std::wstring::npos) foundMessages.push_back(i);
        lines.clear();
        const auto add = [&](Kind kind, int index, int id) { lines.push_back({ kind, index, static_cast<long long>(kind) << 32 | unsigned(id) }); };
        if (!foundChats.empty()) add(Kind::Header, 0, 0);
        for (int i : foundChats) add(Kind::Chat, i, chats[i].id);
        if (!foundMessages.empty()) add(Kind::Header, 1, 1);
        for (int i : foundMessages) add(Kind::Message, i, messages[i].id);
        keep(seen);
        stale = true;
        if (laid.size() > 600) laid.clear();
        list.settle();
        show(foundChats, time);

        graphics.draw(headSurface, [&](Painter &painter) {
            const auto cancel = Text::make(graphics, L"Cancel", { .size = 13 });
            const float cancelX = context.width - 12 - cancel.width, fieldRight = cancelX - 8;
            painter.fill(D2D1::RectF(12, 8, fieldRight, 42), 10.f, theme::surface);
            painter.icon(D2D1::RectF(22, 18, 36, 32));
            auto typed = Text::make(graphics, text.empty() ? L"Search" : text, { .size = 14 });
            typed.draw(painter, 42, 8 + (34 - typed.height) / 2, text.empty() ? theme::secondary : theme::text);
            auto count = Text::make(graphics, std::to_wstring(foundChats.size() + foundMessages.size()), { .size = 12 });
            count.draw(painter, fieldRight - 10 - count.width, 8 + (34 - count.height) / 2, theme::secondary);
            cancel.draw(painter, cancelX, 8 + (34 - cancel.height) / 2, theme::accent);
        });
    }

    void keep(const std::vector<std::pair<long long, float>> &seen) {
        std::unordered_map<long long, int> placed;
        for (int i = 0; i < int(lines.size()); i++) placed.emplace(lines[i].key, i);
        for (const auto &[key, y] : seen) {
            const auto found = placed.find(key);
            if (found == placed.end()) continue;
            list.first = found->second;
            list.offset = -y;
            return;
        }
    }

    void show(const std::vector<int> &found, double time) {
        std::map<int, int> next;
        for (int i = 0; i < int(found.size()) && i < 24; i++)
            if (12 + i * 78 < context.width) next[found[i]] = i;
        for (auto &[chat, card] : cards) {
            if (next.count(chat) || card.leaving) continue;
            card.leaving = true;
            card.pop.aim(0, time, 0.2f);
        }
        for (const auto &[chat, place] : next) {
            const float x = 12.f + place * 78;
            auto [at, made] = cards.try_emplace(chat);
            Card &card = at->second;
            if (made) {
                card.layer = graphics.layer();
                card.surface = graphics.surface(64, 82);
                graphics.draw(card.surface, [&](Painter &painter) {
                    const Item &item = chats[chat];
                    drawAvatar(painter, 4, 0, 56, item.name, item.hue, item.online);
                    auto name = Text::make(graphics, item.name, { .size = 11, .maxWidth = 64 });
                    name.draw(painter, std::round((64 - name.width) / 2), 60, theme::text);
                });
                card.layer.content(card.surface);
                strip.add(card.layer);
                card.x.set(x);
                card.pop.set(time < 0 ? 1.f : 0.f);
                if (time >= 0) card.pop.aim(1, time, 0.2f);
            } else {
                card.x.aim(x, time, 0.2f);
                if (card.leaving) card.pop.aim(1, time, 0.2f);
                card.leaving = false;
            }
        }
    }

    void updateStrip(double time) {
        for (auto at = cards.begin(); at != cards.end();) {
            Card &card = at->second;
            const float shown = card.pop.value(time);
            if (card.leaving && !card.pop.running(time)) {
                strip.remove(card.layer);
                graphics.recycle(std::move(card.surface));
                at = cards.erase(at);
                continue;
            }
            card.layer.move(std::round(card.x.value(time)), 0);
            card.layer.opacity(shown);
            const float scale = 0.5f + 0.5f * shown;
            if (scale != card.scale) card.layer.transform(D2D1::Matrix3x2F::Scale(card.scale = scale, scale, { 32, 41 }));
            ++at;
        }
    }

    void updatePinned(const std::vector<Place> &visible) {
        if (visible.empty()) {
            pinned.opacity(0);
            return;
        }
        int which = 0;
        for (int i = visible.front().index; i >= 0; i--)
            if (lines[i].kind == Kind::Header) {
                which = lines[i].index;
                break;
            }
        pinned.opacity(1);
        if (which != pinnedSection) {
            pinnedSection = which;
            if (!pinnedSurface) pinnedSurface = graphics.surface(int(context.width), int(headerHeight));
            graphics.draw(pinnedSurface, [&](Painter &painter) { header(painter, which); });
            pinned.content(pinnedSurface);
        }
        float push = 0;
        for (const auto &place : visible)
            if (place.y > 0 && lines[place.index].kind == Kind::Header) {
                push = std::min(0.f, std::round(place.y) - headerHeight);
                break;
            }
        pinned.move(0, push);
    }

    Context context;
    Graphics &graphics;
    std::vector<Item> chats, messages;
    std::vector<Line> lines;
    std::map<long long, Laid> laid;
    std::map<long long, Row> rows;
    std::map<int, Card> cards;
    std::wstring query;
    List list;
    ScrollBar bar;
    Layer head, strip, content, front, pinned;
    Surface paperSurface, headSurface, pinnedSurface;
    int pinnedSection = -1;
    bool stale = false;
};

}

std::unique_ptr<Scene> makeSearch(Context context, const Script &script) { return std::make_unique<Search>(context, script); }
