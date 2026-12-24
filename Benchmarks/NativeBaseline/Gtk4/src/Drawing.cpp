#include "Drawing.h"
#include <algorithm>
#include <cmath>
#include <numbers>
#include <utility>

NodeHandle Nodes::join() { return NodeHandle(gsk_container_node_new(nodes.data(), guint(nodes.size()))); }

Nodes::~Nodes()
{
    for (auto *node : nodes) gsk_render_node_unref(node);
}

GdkRGBA hsl(double hue, double saturation, double lightness)
{
    const auto channel = [&](double offset) {
        const double place = std::fmod(offset + hue / 30, 12);
        return float(lightness - saturation * std::min(lightness, 1 - lightness) * std::max(-1.0, std::min({ place - 3, 9 - place, 1.0 })));
    };
    return { channel(0), channel(8), channel(4), 1 };
}

GdkRGBA faded(GdkRGBA color, double opacity)
{
    color.alpha *= float(opacity);
    return color;
}

GskRenderNode *roundedColor(const graphene_rect_t &bounds, float radius, const GdkRGBA &color)
{
    GskRoundedRect outline;
    gsk_rounded_rect_init_from_rect(&outline, &bounds, radius);
    const NodeHandle fill(gsk_color_node_new(&color, &bounds));
    return gsk_rounded_clip_node_new(fill.get(), &outline);
}

GskRenderNode *moved(GskRenderNode *node, float x, float y)
{
    if (x == 0 && y == 0) return gsk_render_node_ref(node);
    const graphene_point_t offset = GRAPHENE_POINT_INIT(x, y);
    GskTransform *transform = gsk_transform_translate(nullptr, &offset);
    auto *made = gsk_transform_node_new(node, transform);
    gsk_transform_unref(transform);
    return made;
}

GskRenderNode *textNode(PangoLayout *layout, const GdkRGBA &color, float x, float y)
{
    GtkSnapshot *snapshot = gtk_snapshot_new();
    const graphene_point_t offset = GRAPHENE_POINT_INIT(x, y);
    gtk_snapshot_translate(snapshot, &offset);
    gtk_snapshot_append_layout(snapshot, layout, &color);
    return gtk_snapshot_free_to_node(snapshot);
}

LayoutHandle textLayout(PangoContext *context, const std::string &text, double size, PangoWeight weight)
{
    LayoutHandle layout(pango_layout_new(context));
    PangoFontDescription *font = pango_font_description_from_string("Sans");
    pango_font_description_set_absolute_size(font, size * PANGO_SCALE);
    pango_font_description_set_weight(font, weight);
    pango_layout_set_font_description(layout.get(), font);
    pango_font_description_free(font);
    pango_layout_set_text(layout.get(), text.data(), int(text.size()));
    return layout;
}

void addAvatar(Nodes &nodes, PangoContext *context, const std::string &name, int hue, float x, float y, float side)
{
    const auto frame = GRAPHENE_RECT_INIT(x, y, side, side);
    const graphene_point_t start = GRAPHENE_POINT_INIT(x, y), end = GRAPHENE_POINT_INIT(x, y + side);
    const GskColorStop stops[] = { { 0, hsl(hue, 0.7, 0.62) }, { 1, hsl((hue + 24) % 360, 0.72, 0.48) } };
    const NodeHandle gradient(gsk_linear_gradient_node_new(&frame, &start, &end, stops, 2));
    GskRoundedRect outline;
    gsk_rounded_rect_init_from_rect(&outline, &frame, side / 2);
    nodes.add(gsk_rounded_clip_node_new(gradient.get(), &outline));
    const auto layout = textLayout(context, name.substr(0, g_utf8_next_char(name.c_str()) - name.c_str()), std::round(side * 0.42), PANGO_WEIGHT_SEMIBOLD);
    int textWidth, textHeight;
    pango_layout_get_pixel_size(layout.get(), &textWidth, &textHeight);
    if (auto *letter = textNode(layout.get(), Theme::white, x + std::round((side - float(textWidth)) / 2), y + std::round((side - float(textHeight)) / 2))) nodes.add(letter);
}

Badge::Badge(PangoContext *context, const std::string &duration)
{
    const auto layout = textLayout(context, duration, 11, PANGO_WEIGHT_SEMIBOLD);
    int textWidth, textHeight;
    pango_layout_get_pixel_size(layout.get(), &textWidth, &textHeight);
    width = textWidth + 22;
    height = 18;
    cairo_surface_t *surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, width, height);
    cairo_t *context2d = cairo_create(surface);
    constexpr double corner = 8, quarter = std::numbers::pi / 2;
    cairo_arc(context2d, width - corner, corner, corner, -quarter, 0);
    cairo_arc(context2d, width - corner, height - corner, corner, 0, quarter);
    cairo_arc(context2d, corner, height - corner, corner, quarter, 2 * quarter);
    cairo_arc(context2d, corner, corner, corner, 2 * quarter, 3 * quarter);
    gdk_cairo_set_source_rgba(context2d, &Theme::shade);
    cairo_fill(context2d);
    gdk_cairo_set_source_rgba(context2d, &Theme::icon);
    cairo_rectangle(context2d, 6, 5, 7, 8);
    cairo_fill(context2d);
    gdk_cairo_set_source_rgba(context2d, &Theme::white);
    cairo_move_to(context2d, 16, (height - textHeight) / 2.0);
    pango_cairo_show_layout(context2d, layout.get());
    cairo_destroy(context2d);
    cairo_surface_flush(surface);
    const gsize stride = cairo_image_surface_get_stride(surface);
    GBytes *bytes = g_bytes_new(cairo_image_surface_get_data(surface), stride * height);
    texture.reset(gdk_memory_texture_new(width, height, GDK_MEMORY_DEFAULT, bytes, stride));
    g_bytes_unref(bytes);
    cairo_surface_destroy(surface);
}

void CrossfadeText::set(const std::string &value, double now)
{
    if (value == text) return;
    text = value;
    leaving = std::exchange(shown, textLayout(context, text, size, weight));
    changedAt = leaving ? now : now - length;
}

void CrossfadeText::draw(Nodes &nodes, double now, float x, float centerY) const
{
    const double time = std::clamp((now - changedAt) / length, 0.0, 1.0), share = 1 - (1 - time) * (1 - time);
    for (const auto &[layout, opacity] : { std::pair { leaving.get(), 1 - share }, std::pair { shown.get(), share } }) {
        if (!layout || opacity <= 0) continue;
        int textHeight;
        pango_layout_get_pixel_size(layout, nullptr, &textHeight);
        if (auto *node = textNode(layout, faded(Theme::text, opacity), x, std::round(centerY - float(textHeight) / 2))) nodes.add(node);
    }
}

GskRenderNode *ScrollBar::draw(double now, double top, double width, double height, double contentHeight) const
{
    if (!isMoving(now) || contentHeight <= height) return nullptr;
    const double opacity = 0.7 * std::min(1.0, (shownAt + rest + fade - now) / fade);
    const double length = std::max(32.0, (height - 6) * height / contentHeight), place = 3 + (height - 6 - length) * std::clamp(top / (contentHeight - height), 0.0, 1.0);
    return roundedColor(GRAPHENE_RECT_INIT(float(width - 9), float(place), 6, float(length)), 3, faded(Theme::shade, opacity));
}
