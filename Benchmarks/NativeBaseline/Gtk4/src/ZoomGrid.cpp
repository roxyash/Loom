#include "ZoomGrid.h"
#include <algorithm>
#include <cmath>
#include <numbers>

static double spring(double time)
{
    constexpr double pace = 2 * std::numbers::pi / 0.3, ratio = 0.85;
    static const double length = std::log(1000) / (ratio * pace), damped = pace * std::sqrt(1 - ratio * ratio);
    return time >= length ? 1 : 1 - std::exp(-ratio * pace * time) * (std::cos(damped * time) + ratio * pace / damped * std::sin(damped * time));
}

ZoomGrid::ZoomGrid(const Setting &setting) : tiles(std::move(setting.records.tiles)), pictures(setting.pictures), text(setting.text), width(setting.width), height(setting.height) {}

void ZoomGrid::apply(const Step &step)
{
    if (step.slot == "columns") setColumns(step.value);
}

void ZoomGrid::scroll(double distance) { moveTo(std::clamp(top - distance, 0.0, std::max(0.0, contentHeight() - height))); }

bool ZoomGrid::advance(double time)
{
    const bool wasMoving = share != 1 || scrollBar.isFading(now);
    now = time;
    if (share != 1) share = spring(now - began);
    return std::exchange(isStale, false) || wasMoving;
}

double ZoomGrid::contentHeight() const
{
    const int rows = (int(tiles.size()) + columns - 1) / columns;
    return rows * (cell(columns) + spacing) - spacing;
}

ZoomGrid::Square ZoomGrid::place(int index, int count) const
{
    const double side = cell(count), pitch = side + spacing;
    return { index % count * pitch, index / count * pitch, side };
}

ZoomGrid::Square ZoomGrid::start(int index) const
{
    if (share == 1 || index < flyingFrom || index >= flyingTo) return place(index);
    auto square = place(index, columnsFrom);
    square.y += shift;
    return square;
}

ZoomGrid::Square ZoomGrid::shown(const Placed &tile) const
{
    if (share == 1) return tile.to;
    const auto mix = [this](double from, double to) { return from + (to - from) * share; };
    const double side = std::max(0.0, mix(tile.from.side, tile.to.side));
    return { mix(tile.from.x + tile.from.side / 2, tile.to.x + tile.to.side / 2) - side / 2, mix(tile.from.y + tile.from.side / 2, tile.to.y + tile.to.side / 2) - side / 2, side };
}

void ZoomGrid::setColumns(int count)
{
    if (count == columns) return;
    const double pitch = cell(columns) + spacing;
    const int first = int(top / pitch) * columns;
    const double ahead = place(first).y - top;
    for (auto *group : { &live, &leaving })
        for (auto &tile : *group) tile.from = shown(tile);
    radiusFrom += (radiusTo - radiusFrom) * share;
    radiusTo = count < 9 ? 8 : 2;
    flyingFrom = loadedFrom;
    flyingTo = loadedTo;
    columnsFrom = columns;
    columns = count;
    for (auto *group : { &live, &leaving })
        for (auto &tile : *group) tile.to = place(tile.index);
    share = 0;
    began = now;
    isStale = true;
    shift = 0;
    if (top <= 0.5) return;
    const double before = top;
    moveTo(std::clamp(place(first).y - ahead, 0.0, std::max(0.0, contentHeight() - height)));
    shift = top - before;
    for (auto *group : { &live, &leaving })
        for (auto &tile : *group) tile.from.y += shift;
}

void ZoomGrid::moveTo(double value)
{
    if (value == top) return;
    top = value;
    isStale = true;
    scrollBar.show(now);
}

bool ZoomGrid::isSeen(const Square &square) const { return square.y + square.side > top && square.y < top + height && square.x + square.side > 0 && square.x < width; }

void ZoomGrid::load()
{
    const auto row = [this](double y) { return std::max(0, int(y / (cell(columns) + spacing))) * columns; };
    loadedFrom = std::min(row(top - height * builtAhead), std::max(loadedFrom, row(top - height * keptAhead)));
    loadedTo = std::max(row(top + height * (1 + builtAhead)) + columns, std::min(loadedTo, row(top + height * (1 + keptAhead)) + columns));
}

void ZoomGrid::populate()
{
    load();
    if (share == 1) leaving.clear();
    else std::erase_if(leaving, [this](const Placed &tile) { return !isSeen(shown(tile)); });
    const double pitch = cell(columns) + spacing;
    const int count = int(tiles.size());
    const int first = std::clamp(int(top / pitch) * columns, 0, count), last = std::clamp((int((top + height) / pitch) + 1) * columns, first, count);
    if (!live.empty() && live.front().index == first && live.back().index == last - 1) return;
    std::vector<Placed> next(last - first), gone;
    for (auto *group : { &live, &leaving })
        for (auto &tile : *group) {
            if (tile.index >= first && tile.index < last) next[tile.index - first] = std::move(tile);
            else if (share != 1 && isSeen(shown(tile))) gone.push_back(std::move(tile));
        }
    for (int i = 0; i < int(next.size()); i++)
        if (next[i].index < 0) next[i] = { first + i, start(first + i), place(first + i), {}, 0, nullptr };
    live = std::move(next);
    leaving = std::move(gone);
}

const Badge *ZoomGrid::badge(const std::string &duration) { return &badges.try_emplace(duration, text, duration).first->second; }

GskRenderNode *ZoomGrid::draw(Placed &tile, float radius, bool isStaying)
{
    const auto seen = shown(tile);
    const float left = std::round(float(seen.x)), upper = std::round(float(seen.y - top)), right = std::round(float(seen.x + seen.side)), lower = std::round(float(seen.y - top + seen.side));
    if (lower <= 0 || upper >= height || right <= 0 || left >= width) return nullptr;
    const auto &source = tiles[tile.index];
    const auto frame = GRAPHENE_RECT_INIT(left, upper, right - left, lower - upper);
    if (const int side = int(cell(columns)); isStaying && tile.photoSide != side) {
        if (auto photo = pictures.photo(source.photo, side)) {
            tile.photo = std::move(photo);
            tile.photoSide = side;
        }
    }
    NodeHandle content(tile.photo ? gsk_texture_node_new(tile.photo.get(), &frame) : nullptr);
    if (!content) {
        const auto color = hsl(source.hue, 0.34, 0.76);
        content.reset(gsk_color_node_new(&color, &frame));
    }
    if (source.isVideo) {
        if (!tile.badge) tile.badge = badge(source.duration);
        const auto corner = tile.badge->placed(right - 5, lower - 5);
        const NodeHandle label(gsk_texture_node_new(tile.badge->texture.get(), &corner));
        GskRenderNode *both[] = { content.get(), label.get() };
        content.reset(gsk_container_node_new(both, 2));
    }
    GskRoundedRect outline;
    gsk_rounded_rect_init_from_rect(&outline, &frame, radius);
    return gsk_rounded_clip_node_new(content.get(), &outline);
}

NodeHandle ZoomGrid::draw()
{
    populate();
    Nodes nodes;
    const float radius = float(radiusFrom + (radiusTo - radiusFrom) * share);
    for (auto &tile : leaving)
        if (auto *node = draw(tile, radius, false)) nodes.add(node);
    for (auto &tile : live)
        if (auto *node = draw(tile, radius, true)) nodes.add(node);
    if (auto *bar = scrollBar.draw(now, top, width, height, contentHeight())) nodes.add(bar);
    return nodes.join();
}
