#include "StreamedText.h"
#include <QtQuick/private/qquicktextnode_p.h>
#include <algorithm>

static constexpr int linesPerPart = 6, unitsPerPart = 1024;

class StreamedText::Part : public QQuickItem {
public:
    Part(QQuickItem *parent, const QColor &color) : QQuickItem(parent), color(color) { setFlag(ItemHasContents); }

    QTextLayout layout;
    int start = 0, end = 0, lines = 0;
    qreal widest = 0;

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override
    {
        auto *node = static_cast<QQuickTextNode *>(old);
        if (node) return node;
        node = new QQuickTextNode(this);
        node->setUseNativeRenderer(true);
        node->addTextLayout({}, &layout, color, QQuickText::Normal, {}, {}, {}, {}, -1, -1, 0, lines);
        return node;
    }

private:
    QColor color;
};

StreamedText::~StreamedText() { qDeleteAll(parts); }

int StreamedText::settledParts(const Formatted &next) const
{
    const auto letters = std::mismatch(shown.text.cbegin(), shown.text.cend(), next.text.cbegin(), next.text.cend());
    qsizetype same = letters.first - shown.text.cbegin();
    const auto runs = std::mismatch(shown.runs.cbegin(), shown.runs.cend(), next.runs.cbegin(), next.runs.cend());
    if (runs.first != shown.runs.cend()) same = qMin<qsizetype>(same, runs.first->start);
    if (runs.second != next.runs.cend()) same = qMin<qsizetype>(same, runs.second->start);
    int kept = 0;
    while (kept + 1 < int(parts.size()) && parts[kept + 1]->start + parts[kept + 1]->layout.lineAt(0).textLength() < same) kept++;
    return kept;
}

void StreamedText::setContent(const Formatted &value)
{
    if (value == shown) return;
    const int kept = settledParts(value);
    shown = value;
    emit contentChanged();
    if (isComponentComplete()) arrange(kept);
}

void StreamedText::setVisibleTop(qreal value)
{
    if (value == visibleTop) return;
    visibleTop = value;
    emit visibleChanged();
    cull();
}

void StreamedText::setVisibleBottom(qreal value)
{
    if (value == visibleBottom) return;
    visibleBottom = value;
    emit visibleChanged();
    cull();
}

void StreamedText::componentComplete()
{
    QQuickItem::componentComplete();
    arrange(0);
}

void StreamedText::arrange(int kept)
{
    while (int(parts.size()) > kept) {
        delete parts.back();
        parts.pop_back();
    }
    const auto grid = Formatted::grid(pixelSize, QFont::Normal);
    const int length = int(shown.text.size());
    qreal y = 0;
    for (const auto *part : parts) y += part->lines * (grid.height + grid.spacing);
    for (int start = kept > 0 ? parts.back()->end : 0; start < length;) {
        auto *part = new Part(this, color);
        int size = length - start;
        if (size > unitsPerPart) {
            const auto space = shown.text.lastIndexOf(u' ', start + unitsPerPart);
            size = space > start ? int(space) + 1 - start : unitsPerPart;
        }
        const bool isLast = start + size == length;
        QTextOption option;
        option.setWrapMode(QTextOption::WrapAtWordBoundaryOrAnywhere);
        part->layout.setCacheEnabled(true);
        part->layout.setFont(grid.font);
        part->layout.setTextOption(option);
        part->layout.setText(shown.text.mid(start, size));
        part->layout.setFormats(shown.formats(start, start + size, pixelSize, accent));
        part->start = part->end = start;
        part->layout.beginLayout();
        while (part->lines < linesPerPart) {
            auto line = part->layout.createLine();
            if (!line.isValid()) break;
            line.setLineWidth(maximumWidth);
            const int end = line.textStart() + line.textLength();
            if (!isLast && end >= size && part->lines > 0) break;
            line.setPosition({ 0, part->lines * (grid.height + grid.spacing) + grid.height - 2 * grid.spacing - line.ascent() });
            part->widest = qMax(part->widest, line.naturalTextWidth());
            part->end = start + end;
            part->lines++;
        }
        part->layout.endLayout();
        part->setPosition({ 0, y });
        part->setSize({ maximumWidth, part->lines * (grid.height + grid.spacing) });
        y += part->height();
        start = part->end;
        parts.push_back(part);
    }
    qreal widest = 0;
    for (const auto *part : parts) widest = qMax(widest, part->widest);
    setImplicitSize(qCeil(qMin(widest, maximumWidth)), parts.empty() ? 0 : y - grid.spacing);
    cull();
}

void StreamedText::cull()
{
    for (auto *part : parts) part->setVisible(part->y() < visibleBottom && part->y() + part->height() > visibleTop);
}
