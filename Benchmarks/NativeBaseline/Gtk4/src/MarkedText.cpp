#include "MarkedText.h"

static void addRun(Nodes &nodes, PangoGlyphItem *run, const Mark &mark, const GdkRGBA &color, float x, float baseline, const PangoRectangle &line)
{
    const bool isMarked = !(run->item->analysis.flags & PANGO_ANALYSIS_FLAG_IS_ELLIPSIS) && run->item->offset < mark.end && run->item->offset + run->item->length > mark.start;
    if (isMarked) {
        const auto behind = GRAPHENE_RECT_INIT(x, baseline + float(line.y) / PANGO_SCALE, float(pango_glyph_string_get_width(run->glyphs)) / PANGO_SCALE, float(line.height) / PANGO_SCALE);
        nodes.add(roundedColor(behind, 3, faded(Theme::accent, 0.15)));
    }
    const graphene_point_t offset = GRAPHENE_POINT_INIT(x, baseline);
    if (auto *node = gsk_text_node_new(run->item->analysis.font, run->glyphs, isMarked ? &Theme::accent : &color, &offset)) nodes.add(node);
}

void addMarkedText(Nodes &nodes, PangoLayout *layout, const Mark &mark, const GdkRGBA &color, float x, float y)
{
    if (mark.start == mark.end) {
        if (auto *node = textNode(layout, color, x, y)) nodes.add(node);
        return;
    }
    PangoAttribute *change = pango_attr_foreground_new(0, 0, 0);
    change->start_index = guint(mark.start);
    change->end_index = guint(mark.end);
    PangoAttrList *changes = pango_attr_list_new();
    pango_attr_list_insert(changes, change);
    const char *content = pango_layout_get_text(layout);
    PangoLayoutIter *iterator = pango_layout_get_iter(layout);
    do {
        auto *run = pango_layout_iter_get_run_readonly(iterator);
        if (!run) continue;
        PangoRectangle extents;
        pango_layout_iter_get_run_extents(iterator, nullptr, &extents);
        const float baseline = y + float(pango_layout_iter_get_baseline(iterator)) / PANGO_SCALE;
        float left = x + float(extents.x) / PANGO_SCALE;
        const PangoRectangle line { 0, extents.y - pango_layout_iter_get_baseline(iterator), 0, extents.height };
        if (run->item->offset >= mark.end || run->item->offset + run->item->length <= mark.start) {
            addRun(nodes, run, mark, color, left, baseline, line);
            continue;
        }
        GSList *parts = pango_glyph_item_apply_attrs(pango_glyph_item_copy(run), content, changes);
        if (run->item->analysis.level % 2) parts = g_slist_reverse(parts);
        for (GSList *part = parts; part; part = part->next) {
            auto *piece = static_cast<PangoGlyphItem *>(part->data);
            addRun(nodes, piece, mark, color, left, baseline, line);
            left += float(pango_glyph_string_get_width(piece->glyphs)) / PANGO_SCALE;
            pango_glyph_item_free(piece);
        }
        g_slist_free(parts);
    } while (pango_layout_iter_next_run(iterator));
    pango_layout_iter_free(iterator);
    pango_attr_list_unref(changes);
}
