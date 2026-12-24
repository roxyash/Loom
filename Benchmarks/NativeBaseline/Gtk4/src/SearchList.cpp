#include "SearchList.h"
#include <algorithm>
#include <cmath>

static std::string lowered(const std::string &text)
{
    char *made = g_utf8_strdown(text.data(), gssize(text.size()));
    std::string result = made;
    g_free(made);
    return result;
}

static Mark matchOf(const std::string &text, const std::string &lower, const std::string &query)
{
    const auto at = query.empty() ? std::string::npos : lower.find(query);
    if (at == std::string::npos) return {};
    if (text.size() == lower.size()) return { int(at), int(at + query.size()) };
    const auto *start = g_utf8_offset_to_pointer(text.c_str(), g_utf8_pointer_to_offset(lower.c_str(), lower.c_str() + at));
    return { int(start - text.c_str()), int(g_utf8_offset_to_pointer(start, g_utf8_strlen(query.c_str(), -1)) - text.c_str()) };
}

static LayoutHandle boundedLayout(PangoContext *context, const std::string &text, double size, PangoWeight weight, float width, int lines)
{
    auto layout = textLayout(context, text, size, weight);
    pango_layout_set_width(layout.get(), int(width * PANGO_SCALE));
    pango_layout_set_height(layout.get(), -lines);
    pango_layout_set_wrap(layout.get(), PANGO_WRAP_WORD_CHAR);
    pango_layout_set_ellipsize(layout.get(), PANGO_ELLIPSIZE_END);
    return layout;
}

static float heightOf(PangoLayout *layout)
{
    int height;
    pango_layout_get_pixel_size(layout, nullptr, &height);
    return float(height);
}

static float widthOf(PangoLayout *layout)
{
    int width;
    pango_layout_get_pixel_size(layout, &width, nullptr);
    return float(width);
}

static double eased(double share) { return share < 0.5 ? 2 * share * share : 1 - 2 * (1 - share) * (1 - share); }

SearchList::SearchList(const Setting &setting) : text(setting.text), width(float(setting.width)), height(float(setting.height))
{
    auto &records = setting.records;
    foundChats = int(records.chats.size());
    entries.reserve(records.chats.size() + records.messages.size());
    for (auto &chat : records.chats) entries.push_back({ true, chat.isOnline, chat.hue, chat.title, chat.text, "", lowered(chat.title), lowered(chat.text) });
    for (auto &message : records.messages) entries.push_back({ false, false, message.hue, message.sender, message.text, message.time, "", lowered(message.text) });
    records.chats = {};
    records.messages = {};
    for (int i = 0; i < int(entries.size()); i++) found.push_back(i);
    chatsHeader = header("CHATS");
    messagesHeader = header("MESSAGES");
    showPeople();
    for (auto &person : people) person.appearedAt = -1;
    drawField();
}

void SearchList::apply(const Step &step)
{
    if (step.slot == "query") setQuery(step.value);
}

void SearchList::scroll(double distance)
{
    if (distance == 0) return;
    firstOffset -= distance;
    results.reset();
    isStale = true;
    scrollBar.show(now);
}

bool SearchList::advance(double time)
{
    const bool wasMoving = std::any_of(people.begin(), people.end(), [this](const Person &person) { return now < std::max({ person.movedAt, person.appearedAt, person.leftAt }) + slide; }) || scrollBar.isFading(now);
    now = time;
    std::erase_if(people, [this](const Person &person) { return person.isLeaving && now >= person.leftAt + slide; });
    return std::exchange(isStale, false) || wasMoving;
}

void SearchList::setQuery(const std::string &value)
{
    if (value == query) return;
    query = value;
    queryNumber++;
    const auto wanted = lowered(query);
    found.clear();
    for (int i = 0; i < int(entries.size()); i++) {
        if (i > 0 && entries[i - 1].isChat && !entries[i].isChat) foundChats = int(found.size());
        const auto &entry = entries[i];
        if (entry.lowerBody.find(wanted) != std::string::npos || (entry.isChat && entry.lowerName.find(wanted) != std::string::npos)) found.push_back(i);
    }
    showPeople();
    drawField();
    results.reset();
    isStale = true;
}

int SearchList::rowCount() const { return int(found.size()) + (foundChats > 0) + (foundChats < int(found.size())); }

SearchList::Row SearchList::rowAt(int row) const
{
    const int chatsHeaders = foundChats > 0;
    if (row < foundChats + chatsHeaders) return row < chatsHeaders ? Row { Row::Kind::Header, 0 } : Row { Row::Kind::Entry, found[row - chatsHeaders] };
    row -= foundChats + chatsHeaders;
    return row == 0 ? Row { Row::Kind::Header, 1 } : Row { Row::Kind::Entry, found[foundChats + row - 1] };
}

float SearchList::heightOf(int row)
{
    const auto at = rowAt(row);
    if (at.kind == Row::Kind::Header) return headerHeight;
    return entries[at.index].isChat ? chatHeight : shaped(at.index).height;
}

double SearchList::estimatedY(int row) const
{
    const int chatRows = foundChats > 0 ? foundChats + 1 : 0;
    if (row <= chatRows) return row > 0 ? headerHeight + (row - 1) * double(chatHeight) : 0;
    return (chatRows ? headerHeight + foundChats * double(chatHeight) : 0) + headerHeight + (row - chatRows - 1) * messageHeight;
}

void SearchList::settle()
{
    const int count = rowCount();
    if (!count) {
        firstRow = 0;
        firstOffset = 0;
        return;
    }
    firstRow = std::min(firstRow, count - 1);
    while (firstRow < count - 1 && firstOffset >= heightOf(firstRow)) firstOffset -= heightOf(firstRow++);
    double below = -firstOffset;
    for (int row = firstRow; row < count && below < height - resultsTop; row++) below += heightOf(row);
    if (below < height - resultsTop) firstOffset -= height - resultsTop - below;
    while (firstRow > 0 && firstOffset < 0) firstOffset += heightOf(--firstRow);
    firstOffset = std::max(0.0, firstOffset);
}

SearchList::Shaped &SearchList::shaped(int index)
{
    auto &line = lines[index];
    if (line.body) return line;
    const auto &entry = entries[index];
    constexpr float side = 40, gap = 2;
    const float room = width - textLeft - 14, inset = entry.isChat ? 7 : 8;
    line.name = boundedLayout(text, entry.name, 14, PANGO_WEIGHT_SEMIBOLD, room, 1);
    line.body = boundedLayout(text, entry.body, entry.isChat ? 12 : 13, PANGO_WEIGHT_NORMAL, room, entry.isChat ? 1 : 3);
    if (!entry.isChat) line.time = textLayout(text, entry.time, 12, PANGO_WEIGHT_NORMAL);
    const float nameHeight = ::heightOf(line.name.get()), bodyHeight = ::heightOf(line.body.get());
    line.nameY = entry.isChat ? inset + std::round((side - nameHeight - gap - bodyHeight) / 2) : inset;
    line.bodyY = line.nameY + nameHeight + gap;
    line.height = entry.isChat ? chatHeight : std::max(side, nameHeight + gap + bodyHeight) + 2 * inset;
    Nodes avatar;
    addAvatar(avatar, text, entry.name, entry.hue, 14, inset, side);
    line.avatar = avatar.join();
    return line;
}

void SearchList::mark(int index, Shaped &line)
{
    if (line.markedFor == queryNumber) return;
    line.markedFor = queryNumber;
    const auto &entry = entries[index];
    const auto wanted = lowered(query);
    Nodes nodes;
    nodes.add(gsk_render_node_ref(line.avatar.get()));
    addMarkedText(nodes, line.name.get(), entry.isChat ? matchOf(entry.name, entry.lowerName, wanted) : Mark {}, Theme::text, textLeft, line.nameY);
    if (line.time) nodes.add(textNode(line.time.get(), Theme::secondary, width - 14 - widthOf(line.time.get()), line.nameY + 1));
    addMarkedText(nodes, line.body.get(), matchOf(entry.body, entry.lowerBody, wanted), Theme::secondary, textLeft, line.bodyY);
    line.node = nodes.join();
}

void SearchList::showPeople()
{
    constexpr int most = 24;
    std::vector<Person> next;
    for (int place = 0; place < std::min(most, foundChats); place++) {
        const double x = 12 + place * 78;
        const auto known = std::find_if(people.begin(), people.end(), [&](const Person &person) { return person.entry == found[place]; });
        if (known == people.end()) {
            next.push_back({ found[place], x, x, now, now });
            continue;
        }
        if (known->to != x) {
            known->from = personX(*known);
            known->to = x;
            known->movedAt = now;
        }
        if (std::exchange(known->isLeaving, false)) known->appearedAt = now;
        next.push_back(std::move(*known));
        people.erase(known);
    }
    for (auto &person : people) {
        if (!std::exchange(person.isLeaving, true)) person.leftAt = now;
        next.push_back(std::move(person));
    }
    people = std::move(next);
}

double SearchList::personX(const Person &person) const { return person.from + (person.to - person.from) * eased(std::clamp((now - person.movedAt) / slide, 0.0, 1.0)); }

void SearchList::drawPerson(Nodes &nodes, Person &person)
{
    constexpr float roomWidth = 64, side = 56, dot = 14;
    const float x = std::round(float(personX(person)));
    if (x + roomWidth <= 0 || x >= width) return;
    if (!person.node) {
        const auto &entry = entries[person.entry];
        Nodes parts;
        addAvatar(parts, text, entry.name, entry.hue, 4, 2, side);
        if (entry.isOnline) {
            parts.add(roundedColor(GRAPHENE_RECT_INIT(4 + side - dot, 2 + side - dot, dot, dot), dot / 2, Theme::background));
            parts.add(roundedColor(GRAPHENE_RECT_INIT(6 + side - dot, 4 + side - dot, dot - 4, dot - 4), dot / 2 - 2, Theme::green));
        }
        const auto name = boundedLayout(text, entry.name, 11, PANGO_WEIGHT_NORMAL, roomWidth, 1);
        pango_layout_set_alignment(name.get(), PANGO_ALIGN_CENTER);
        parts.add(textNode(name.get(), Theme::text, 0, 62));
        person.node = parts.join();
    }
    const double share = person.isLeaving ? 1 - (now - person.leftAt) / slide : std::min(1.0, (now - person.appearedAt) / slide);
    if (share >= 1) {
        nodes.add(moved(person.node.get(), x, 50));
        return;
    }
    if (share <= 0) return;
    const float scale = 0.6f + 0.4f * float(eased(share));
    const graphene_point_t middle = GRAPHENE_POINT_INIT(x + roomWidth / 2, 50 + 41), back = GRAPHENE_POINT_INIT(-roomWidth / 2, -41);
    GskTransform *transform = gsk_transform_translate(gsk_transform_scale(gsk_transform_translate(nullptr, &middle), scale, scale), &back);
    const NodeHandle placed(gsk_transform_node_new(person.node.get(), transform));
    gsk_transform_unref(transform);
    nodes.add(gsk_opacity_node_new(placed.get(), float(share)));
}

NodeHandle SearchList::drawPeople()
{
    Nodes nodes;
    for (auto &person : people) drawPerson(nodes, person);
    return nodes.join();
}

void SearchList::drawField()
{
    constexpr float top = 8, side = 34;
    Nodes nodes;
    const auto cancel = textLayout(text, "Cancel", 13, PANGO_WEIGHT_NORMAL), total = textLayout(text, std::to_string(found.size()), 12, PANGO_WEIGHT_NORMAL),
               typed = textLayout(text, query.empty() ? "Search" : query, 14, PANGO_WEIGHT_NORMAL);
    const float cancelX = width - 12 - widthOf(cancel.get()), fieldWidth = cancelX - 20;
    const auto middle = [](const LayoutHandle &layout) { return top + std::round((side - ::heightOf(layout.get())) / 2); };
    nodes.add(roundedColor(GRAPHENE_RECT_INIT(12, top, fieldWidth, side), 10, Theme::surface));
    const auto glass = GRAPHENE_RECT_INIT(22, top + 10, 14, 14);
    nodes.add(gsk_color_node_new(&Theme::icon, &glass));
    nodes.add(textNode(typed.get(), query.empty() ? Theme::secondary : Theme::text, 42, middle(typed)));
    nodes.add(textNode(total.get(), Theme::secondary, 12 + fieldWidth - 10 - widthOf(total.get()), middle(total)));
    nodes.add(textNode(cancel.get(), Theme::accent, cancelX, middle(cancel)));
    field = nodes.join();
}

NodeHandle SearchList::header(const char *title) const
{
    Nodes nodes;
    const auto frame = GRAPHENE_RECT_INIT(0, 0, width, headerHeight);
    nodes.add(gsk_color_node_new(&Theme::surface, &frame));
    nodes.add(textNode(textLayout(text, title, 12, PANGO_WEIGHT_SEMIBOLD).get(), Theme::secondary, 14, 6));
    return nodes.join();
}

NodeHandle SearchList::drawResults()
{
    settle();
    Nodes nodes, headers;
    const int count = rowCount();
    const float limit = height - resultsTop;
    std::map<int, Shaped> seen;
    int pinned = -1;
    float pinnedY = 0, y = -std::round(float(firstOffset));
    if (count) pinned = foundChats > 0 && firstRow <= foundChats ? 0 : 1;
    for (int row = firstRow; row < count && y < limit; row++) {
        const auto at = rowAt(row);
        const float rowHeight = heightOf(row);
        if (at.kind == Row::Kind::Header) {
            if (at.index != pinned) {
                headers.add(moved(messagesHeader.get(), 0, y));
                pinnedY = std::min(0.f, y - headerHeight);
            }
        } else {
            auto &line = shaped(at.index);
            mark(at.index, line);
            nodes.add(moved(line.node.get(), 0, y));
            seen.insert(lines.extract(at.index));
        }
        y += rowHeight;
    }
    lines = std::move(seen);
    if (pinned >= 0) headers.add(moved((pinned ? messagesHeader : chatsHeader).get(), 0, pinnedY));
    nodes.add(headers.join().release());
    const auto frame = GRAPHENE_RECT_INIT(0, resultsTop, width, limit);
    const auto rows = nodes.join();
    const NodeHandle placed(moved(rows.get(), 0, resultsTop));
    return NodeHandle(gsk_clip_node_new(placed.get(), &frame));
}

NodeHandle SearchList::draw()
{
    Nodes nodes;
    nodes.add(gsk_render_node_ref(field.get()));
    nodes.add(drawPeople().release());
    if (!results) results = drawResults();
    nodes.add(gsk_render_node_ref(results.get()));
    const double top = estimatedY(firstRow) + firstOffset;
    if (const NodeHandle bar(scrollBar.draw(now, top, width, height - resultsTop, estimatedY(rowCount()))); bar) nodes.add(moved(bar.get(), 0, resultsTop));
    return nodes.join();
}
