#include "FormattedText.h"
#include <QFontMetricsF>
#include <QJsonObject>
#include <QtMath>
#include <QtQuick/private/qquicktextnode_p.h>

Formatted Formatted::matching(const QString &text, const QString &lower, const QString &query)
{
    Formatted made { text, {} };
    const auto at = query.isEmpty() ? -1 : lower.indexOf(query);
    if (at >= 0) made.runs.append({ int(at), int(query.size()), Match });
    return made;
}

Formatted Formatted::markdown(const QString &source)
{
    Formatted made;
    made.text.reserve(source.size());
    const QStringView all(source);
    qsizetype at = 0;
    const auto enclosed = [&](QStringView mark, quint8 style) {
        if (!all.sliced(at).startsWith(mark)) return false;
        const auto end = all.indexOf(mark, at + mark.size());
        if (end < 0) return false;
        const auto inner = all.sliced(at + mark.size(), end - at - mark.size());
        made.runs.append({ int(made.text.size()), int(inner.size()), style });
        made.text += inner;
        at = end + mark.size();
        return true;
    };
    while (at < all.size()) {
        const auto letter = all[at];
        if (letter == u'*' && enclosed(u"**", Bold)) continue;
        if (letter == u'|' && enclosed(u"||", Spoiler)) continue;
        if (letter == u'`' && enclosed(u"`", Code)) continue;
        if (letter == u'[') {
            const auto middle = all.indexOf(u"](", at), end = middle < 0 ? -1 : all.indexOf(u')', middle);
            if (end > 0) {
                const auto inner = all.sliced(at + 1, middle - at - 1);
                made.runs.append({ int(made.text.size()), int(inner.size()), Link });
                made.text += inner;
                at = end + 1;
                continue;
            }
        }
        made.text += letter;
        at++;
    }
    return made;
}

QList<QTextLayout::FormatRange> Formatted::formats(int from, int to, qreal pixelSize, const QColor &accent) const
{
    QList<QTextLayout::FormatRange> formats;
    formats.reserve(runs.size());
    for (const auto &run : runs) {
        const int start = qMax(run.start, from), end = qMin(run.start + run.length, to);
        if (start >= end) continue;
        QTextCharFormat format;
        if (run.style & Bold) format.setFontWeight(QFont::DemiBold);
        if (run.style & Italic) format.setFontItalic(true);
        if (run.style & Strike) format.setFontStrikeOut(true);
        if (run.style & Code) {
            format.setFontFamilies({ QStringLiteral("DejaVu Sans Mono") });
            format.setProperty(QTextFormat::FontPixelSize, int(pixelSize - 1));
        }
        if (run.style & Link) format.setForeground(accent);
        if (run.style & Spoiler) format.setForeground(Qt::transparent);
        if (run.style & Match) format.setForeground(accent);
        if (run.style & (Match | Shade)) {
            auto behind = accent;
            behind.setAlphaF(0.15f);
            format.setBackground(behind);
        }
        formats.append({ start - from, end - start, format });
    }
    return formats;
}

Formatted::Grid Formatted::grid(qreal pixelSize, int weight)
{
    QFont font;
    font.setPixelSize(int(pixelSize));
    font.setWeight(QFont::Weight(weight));
    const QFontMetricsF metrics(font);
    const qreal height = qFloor(metrics.ascent() + metrics.descent());
    return { font, height, qreal(qFloor(height * 0.12)) };
}

Formatted Formatted::spans(const QJsonArray &items)
{
    Formatted made;
    for (const auto &item : items) {
        const auto fields = item.toObject();
        const auto text = fields["text"].toString();
        quint8 style = 0;
        if (fields["weight"].toString() == u"semibold") style |= Bold;
        if (fields["italic"].toBool()) style |= Italic;
        if (fields["code"].toBool()) style |= Code;
        if (fields["strike"].toBool()) style |= Strike;
        if (fields.contains("link")) style |= Link;
        if (fields.contains("background")) style |= Shade;
        if (style) made.runs.append({ int(made.text.size()), int(text.size()), style });
        made.text += text;
    }
    return made;
}

FormattedText::FormattedText(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents);
    layout.setCacheEnabled(true);
}

void FormattedText::setContent(const Formatted &value)
{
    if (value == shown) return;
    shown = value;
    emit contentChanged();
    arrange();
}

void FormattedText::setPixelSize(qreal value)
{
    if (value == pixelSize) return;
    pixelSize = value;
    emit styleChanged();
    arrange();
}

void FormattedText::setWeight(int value)
{
    if (value == weight) return;
    weight = value;
    emit styleChanged();
    arrange();
}

void FormattedText::setColor(const QColor &value)
{
    if (value == color) return;
    color = value;
    emit styleChanged();
    isStale = true;
    update();
}

void FormattedText::setAccent(const QColor &value)
{
    if (value == accent) return;
    accent = value;
    emit styleChanged();
    arrange();
}

void FormattedText::setMaximumLines(int value)
{
    if (value == maximumLines) return;
    maximumLines = value;
    emit styleChanged();
    arrange();
}

void FormattedText::setMaximumWidth(qreal value)
{
    if (value == maximumWidth) return;
    maximumWidth = value;
    emit styleChanged();
    arrange();
}

void FormattedText::componentComplete()
{
    QQuickItem::componentComplete();
    arrange();
}

void FormattedText::arrange()
{
    if (!isComponentComplete()) return;
    const auto [font, height, spacing] = Formatted::grid(pixelSize, weight);
    const QFontMetricsF metrics(font);
    const qreal limit = maximumWidth > 0 ? maximumWidth : 1e6;
    QTextOption option;
    option.setWrapMode(maximumLines == 1 ? QTextOption::NoWrap : QTextOption::WrapAtWordBoundaryOrAnywhere);
    layout.setFont(font);
    layout.setTextOption(option);
    const auto flow = [&, height = height, spacing = spacing](const QString &text) {
        layout.setText(text);
        layout.setFormats(shown.formats(0, int(text.size()), pixelSize, accent));
        int cut = -1;
        layout.beginLayout();
        for (int count = 0;; count++) {
            auto line = layout.createLine();
            if (!line.isValid()) break;
            if (maximumLines > 0 && count == maximumLines) {
                cut = layout.lineAt(count - 1).textStart();
                break;
            }
            line.setLineWidth(limit);
            line.setPosition({ 0, count * (height + spacing) + height - 2 * spacing - line.ascent() });
            if (maximumLines == count + 1 && line.naturalTextWidth() > limit) cut = line.textStart();
        }
        layout.endLayout();
        return cut;
    };
    const int cut = flow(shown.text);
    if (cut >= 0) flow(shown.text.left(cut) + metrics.elidedText(shown.text.mid(cut), Qt::ElideRight, limit));
    const int lines = maximumLines > 0 ? qMin(maximumLines, layout.lineCount()) : layout.lineCount();
    qreal width = 0;
    for (int i = 0; i < lines; i++) width = qMax(width, layout.lineAt(i).naturalTextWidth());
    setImplicitSize(qCeil(qMin(width, limit)), shown.text.isEmpty() ? 0 : lines * height + (lines - 1) * spacing);
    QVector<QRectF> covered;
    for (const auto &run : std::as_const(shown.runs)) {
        if (!(run.style & Formatted::Spoiler)) continue;
        for (int i = 0; i < lines; i++) {
            const auto line = layout.lineAt(i);
            const int from = qMax(run.start, line.textStart()), to = qMin(run.start + run.length, line.textStart() + line.textLength());
            if (from < to) covered.append(QRectF(QPointF(line.cursorToX(from), i * (height + spacing)), QPointF(line.cursorToX(to), i * (height + spacing) + height)).normalized());
        }
    }
    if (covered != hidden) {
        hidden = covered;
        emit arranged();
    }
    isStale = true;
    update();
}

QSGNode *FormattedText::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    auto *node = static_cast<QQuickTextNode *>(old);
    if (!isStale && node) return node;
    isStale = false;
    if (!node) {
        node = new QQuickTextNode(this);
        node->setUseNativeRenderer(true);
    }
    node->deleteContent();
    const int lines = maximumLines > 0 ? qMin(maximumLines, layout.lineCount()) : layout.lineCount();
    if (lines > 0) node->addTextLayout({}, &layout, color, QQuickText::Normal, {}, accent, {}, {}, -1, -1, 0, lines);
    return node;
}
