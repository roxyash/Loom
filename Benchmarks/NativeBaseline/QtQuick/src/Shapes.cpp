#include "Shapes.h"
#include <QSGGeometryNode>
#include <QSGVertexColorMaterial>
#include <QtMath>

namespace {

using Point = QSGGeometry::ColoredPoint2D;

QSGGeometryNode *prepared(QSGNode *old, int vertices)
{
    auto *node = static_cast<QSGGeometryNode *>(old);
    if (!node) {
        node = new QSGGeometryNode;
        auto *geometry = new QSGGeometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), vertices);
        geometry->setDrawingMode(QSGGeometry::DrawTriangles);
        node->setGeometry(geometry);
        auto *material = new QSGVertexColorMaterial;
        material->setFlag(QSGMaterial::Blending);
        node->setMaterial(material);
        node->setFlags(QSGNode::OwnsGeometry | QSGNode::OwnsMaterial);
    } else if (node->geometry()->vertexCount() != vertices) {
        node->geometry()->allocate(vertices);
    }
    node->markDirty(QSGNode::DirtyGeometry);
    return node;
}

struct Ink {
    uchar r, g, b, a;

    Ink(const QColor &color, qreal opacity = 1)
    {
        const qreal alpha = color.alphaF() * opacity;
        r = uchar(color.red() * alpha + 0.5);
        g = uchar(color.green() * alpha + 0.5);
        b = uchar(color.blue() * alpha + 0.5);
        a = uchar(255 * alpha + 0.5);
    }
};

void quad(Point *&at, const QPointF (&corners)[4], const Ink &first, const Ink &second)
{
    static constexpr int order[] = { 0, 1, 2, 2, 1, 3 };
    for (int i : order) {
        const auto &ink = i < 2 ? first : second;
        (at++)->set(float(corners[i].x()), float(corners[i].y()), ink.r, ink.g, ink.b, ink.a);
    }
}

void rectangle(Point *&at, qreal x, qreal y, qreal width, qreal height, const Ink &ink)
{
    quad(at, { { x, y }, { x + width, y }, { x, y + height }, { x + width, y + height } }, ink, ink);
}

struct Random {
    quint64 state;

    Random(int seed, int number) : state(quint64(seed) * 0x9E3779B97F4A7C15ULL ^ quint64(number) * 0xD1B54A32D192ED03ULL) {}

    qreal next()
    {
        state += 0x9E3779B97F4A7C15ULL;
        quint64 z = state;
        z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
        z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
        return qreal((z ^ (z >> 31)) >> 11) / qreal(1ULL << 53);
    }
};

}

QSGNode *Waveform::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    const int count = peaks.isEmpty() ? 0 : qMax(1, qMin(int(peaks.size()), int(width() / 4)));
    auto *node = prepared(old, count * 6);
    auto *at = node->geometry()->vertexDataAsColoredPoint2D();
    const Ink rest(color), passed(playedColor);
    for (int i = 0; i < count; i++) {
        const qreal bar = qMax(2.0, qBound(0.0f, peaks[i * peaks.size() / count], 1.0f) * height());
        rectangle(at, i * 4, height() - bar, 2, bar, i < played * count ? passed : rest);
    }
    return node;
}

QSGNode *ProgressRing::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    static constexpr int steps = 40;
    auto *node = prepared(old, steps * 18);
    auto *at = node->geometry()->vertexDataAsColoredPoint2D();
    const QPointF center(width() / 2, height() / 2);
    const qreal radius = width() / 2 - 3, turn = 2 * M_PI * qBound(0.05, progress, 1.0) / steps;
    const qreal radii[] = { radius - 1.5, radius - 0.5, radius + 0.5, radius + 1.5 };
    const Ink solid(color), clear(color, 0);
    const Ink inks[] = { clear, solid, solid, clear };
    for (int step = 0; step < steps; step++) {
        const qreal from = step * turn - M_PI / 2, to = from + turn;
        const QPointF a(qCos(from), qSin(from)), b(qCos(to), qSin(to));
        for (int band = 0; band < 3; band++) {
            quad(at, { center + a * radii[band], center + b * radii[band], center + a * radii[band + 1], center + b * radii[band + 1] }, inks[band], inks[band + 1]);
        }
    }
    return node;
}

QSGNode *SpoilerDust::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    static constexpr qreal density = 0.35, most = 6000, side = 10.0 / 9, reach = 10;
    qreal total = 0;
    QVector<QRectF> inner;
    for (const auto &area : areas) {
        const auto rect = area.adjusted(2, 2, -2, -2);
        if (rect.isEmpty()) continue;
        inner.append(rect);
        total += rect.width() * rect.height();
    }
    const qreal rate = qMin(density, most / qMax(1.0, total));
    struct Speck {
        qreal x, y, alpha;
    };
    QVector<Speck> specks;
    specks.reserve(int(total * rate) + inner.size());
    for (int index = 0; index < inner.size(); index++) {
        const auto &rect = inner[index];
        const auto line = rect.adjusted(-2, -2, 2, 2);
        const qreal births = rect.width() * rect.height() * rate;
        const int last = qFloor(time * births), first = qFloor((time - 1) * births) + 1;
        for (int number = first; number <= last; number++) {
            Random random(index + 1, number);
            const qreal age = time - number / births;
            const qreal x = rect.x() + random.next() * rect.width(), y = rect.y() + random.next() * rect.height();
            const qreal angle = random.next() * 2 * M_PI, travel = (random.next() * 2 - 1) * reach * age;
            const qreal glow = age < 0.25 ? 0 : age < 0.5 ? (age - 0.25) * 4 : 1 - (age - 0.5) * 4;
            const qreal alpha = qMin(1.0, random.next() + 0.5 + glow);
            const QRectF speck(x + qCos(angle) * travel - side / 2, y + qSin(angle) * travel - side / 2, side, side);
            if (alpha > 0 && line.contains(speck)) specks.append({ speck.x(), speck.y(), alpha });
        }
    }
    auto *node = prepared(old, int(specks.size()) * 6);
    auto *at = node->geometry()->vertexDataAsColoredPoint2D();
    for (const auto &speck : specks) rectangle(at, speck.x, speck.y, side, side, Ink(color, speck.alpha));
    return node;
}
