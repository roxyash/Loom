#include "MediaGrid.h"
#include <algorithm>
#include <cmath>

static NodeHandle checkMark()
{
    constexpr float side = 22;
    Nodes nodes;
    nodes.add(roundedColor(GRAPHENE_RECT_INIT(0, 0, side, side), side / 2, Theme::white));
    nodes.add(roundedColor(GRAPHENE_RECT_INIT(1.5, 1.5, side - 3, side - 3), side / 2 - 1.5f, Theme::accent));
    const auto icon = GRAPHENE_RECT_INIT(6, 6, 10, 10);
    nodes.add(gsk_color_node_new(&Theme::icon, &icon));
    return nodes.join();
}

MediaGrid::MediaGrid(const Setting &setting)
    : tiles(std::move(setting.records.tiles)), pictures(setting.pictures), text(setting.text), width(setting.width), height(setting.height), cell((width - spacing * (columns - 1)) / columns), check(checkMark()),
      selected(text, 14, PANGO_WEIGHT_SEMIBOLD)
{
    int title = -1;
    for (int i = 0; i < int(tiles.size()); i++) {
        if (tiles[i].isHeader) {
            title = i;
            titles.push_back(int(rows.size()));
            rows.push_back({ contentHeight, title, i, 0 });
            contentHeight += sectionHeight + spacing;
        } else {
            if (rows.empty() || rows.back().count == 0 || rows.back().count == columns) {
                rows.push_back({ contentHeight, title, i, 0 });
                contentHeight += cell + spacing;
            }
            rows.back().count++;
        }
    }
    contentHeight -= spacing;
    selected.set("0 selected", now);
    const auto layout = textLayout(text, "Share", 13, PANGO_WEIGHT_NORMAL);
    int textWidth, textHeight;
    pango_layout_get_pixel_size(layout.get(), &textWidth, &textHeight);
    shareWidth = float(textWidth);
    share.reset(textNode(layout.get(), Theme::accent, 0, -std::round(float(textHeight) / 2)));
}

void MediaGrid::apply(const Step &step)
{
    if (step.slot != "picked") return;
    std::vector<int> next = step.value;
    std::sort(next.begin(), next.end());
    if (next == picked) return;
    picked = std::move(next);
    for (auto &line : live) line.node.reset();
    selected.set(std::to_string(picked.size()) + " selected", now);
    isStale = true;
}

void MediaGrid::scroll(double distance)
{
    const double next = std::clamp(top - distance, 0.0, std::max(0.0, contentHeight - height));
    if (next == top) return;
    top = next;
    isStale = true;
    scrollBar.show(now);
}

bool MediaGrid::advance(double time)
{
    const bool wasMoving = selected.isMoving(now) || scrollBar.isMoving(now);
    now = time;
    return std::exchange(isStale, false) || wasMoving;
}

void MediaGrid::populate()
{
    const auto first = std::upper_bound(rows.begin(), rows.end(), top, [](double value, const Row &row) { return value < row.y; }) - rows.begin() - 1;
    const auto last = std::lower_bound(rows.begin(), rows.end(), top + height, [](const Row &row, double value) { return row.y < value; }) - rows.begin();
    if (!live.empty() && live.front().row == first && live.back().row == last - 1) return;
    std::vector<Line> next(last - first);
    for (auto &line : live)
        if (line.row >= first && line.row < last) next[line.row - first] = std::move(line);
    for (int i = 0; i < int(next.size()); i++) next[i].row = int(first) + i;
    live = std::move(next);
}

void MediaGrid::build(Line &line)
{
    const auto &row = rows[line.row];
    if (!row.count) {
        line.node = section(row.title);
        line.isComplete = true;
        return;
    }
    Nodes nodes, marks;
    line.isComplete = true;
    for (int i = 0; i < row.count; i++) {
        const auto &tile = tiles[row.first + i];
        const auto frame = GRAPHENE_RECT_INIT(std::round(float(i * (cell + spacing))), 0, std::floor(float(cell)), std::floor(float(cell)));
        const float right = frame.origin.x + frame.size.width, lower = frame.size.height;
        if (const auto photo = pictures.photo(tile.photo, int(cell))) {
            nodes.add(gsk_texture_node_new(photo.get(), &frame));
        } else {
            const auto color = hsl(tile.hue, 0.34, 0.76);
            nodes.add(gsk_color_node_new(&color, &frame));
            line.isComplete = false;
        }
        if (tile.isVideo) {
            const auto &badge = badges.try_emplace(tile.duration, text, tile.duration).first->second;
            const auto corner = badge.placed(right - 5, lower - 5);
            marks.add(gsk_texture_node_new(badge.texture.get(), &corner));
        }
        if (std::binary_search(picked.begin(), picked.end(), tile.id)) {
            const auto shade = faded(Theme::shade, 0.5);
            marks.add(gsk_color_node_new(&shade, &frame));
            marks.add(moved(check.get(), right - 28, 6));
        }
    }
    if (!marks.isEmpty()) nodes.add(marks.join().release());
    line.node = nodes.join();
}

NodeHandle MediaGrid::section(int title) const
{
    Nodes nodes;
    const auto frame = GRAPHENE_RECT_INIT(0, 0, float(width), float(sectionHeight));
    const auto color = faded(Theme::background, 0.94);
    nodes.add(gsk_color_node_new(&color, &frame));
    nodes.add(textNode(textLayout(text, tiles[title].title, 14, PANGO_WEIGHT_SEMIBOLD).get(), Theme::text, 12, 8));
    return nodes.join();
}

float MediaGrid::seenY(const Row &row) const { return std::round(float(row.y - top)); }

NodeHandle MediaGrid::grid()
{
    Nodes nodes, sections;
    const bool isRefreshing = std::exchange(hasNewPictures, false);
    for (auto &line : live) {
        if (!line.node || (isRefreshing && !line.isComplete)) build(line);
        const auto &row = rows[line.row];
        if (row.count) nodes.add(moved(line.node.get(), 0, seenY(row)));
        else if (row.y > top) sections.add(moved(line.node.get(), 0, seenY(row)));
    }
    const auto following = std::upper_bound(titles.begin(), titles.end(), top, [this](double value, int row) { return value < rows[row].y; });
    if (following != titles.begin()) {
        const int row = *(following - 1);
        if (pinned.row != row) pinned = { row, section(rows[row].title), true };
        const float limit = following == titles.end() ? 0 : seenY(rows[*following]) - float(sectionHeight + spacing);
        sections.add(moved(pinned.node.get(), 0, std::min(0.f, limit)));
    }
    if (!sections.isEmpty()) nodes.add(sections.join().release());
    return nodes.join();
}

void MediaGrid::drawBar(Nodes &nodes, GskRenderNode *grid)
{
    constexpr float blur = 24, saturation = 1.8f, red = 0.2126f, green = 0.7152f, blue = 0.0722f, rest = 1 - saturation;
    constexpr float values[] = {
        red * rest + saturation, red * rest, red * rest, 0,
        green * rest, green * rest + saturation, green * rest, 0,
        blue * rest, blue * rest, blue * rest + saturation, 0,
        0, 0, 0, 1,
    };
    const auto frame = GRAPHENE_RECT_INIT(float(barMargin), float(height - barMargin - barHeight), float(width - 2 * barMargin), float(barHeight));
    const auto behind = GRAPHENE_RECT_INIT(float(-3 * blur), frame.origin.y - 3 * blur, float(width) + 6 * blur, float(barHeight) + 6 * blur);
    const NodeHandle floor(gsk_color_node_new(&Theme::background, &behind));
    GskRenderNode *layers[] = { floor.get(), grid };
    const NodeHandle whole(gsk_container_node_new(layers, 2)), near(gsk_clip_node_new(whole.get(), &behind)), soft(gsk_blur_node_new(near.get(), 2 * blur)), seen(gsk_clip_node_new(soft.get(), &frame));
    graphene_matrix_t matrix;
    graphene_matrix_init_from_float(&matrix, values);
    graphene_vec4_t offset;
    graphene_vec4_init(&offset, 0, 0, 0, 0);
    const NodeHandle vivid(gsk_color_matrix_node_new(seen.get(), &matrix, &offset));
    GskRoundedRect outline;
    gsk_rounded_rect_init_from_rect(&outline, &frame, float(barHeight / 2));
    nodes.add(gsk_rounded_clip_node_new(vivid.get(), &outline));
    const float center = frame.origin.y + float(barHeight / 2);
    selected.draw(nodes, now, frame.origin.x + 18, center);
    nodes.add(moved(share.get(), frame.origin.x + frame.size.width - 18 - shareWidth, center));
}

NodeHandle MediaGrid::draw()
{
    populate();
    Nodes nodes;
    const auto content = grid();
    nodes.add(gsk_render_node_ref(content.get()));
    if (auto *bar = scrollBar.draw(now, top, width, height, contentHeight)) nodes.add(bar);
    drawBar(nodes, content.get());
    return nodes.join();
}
