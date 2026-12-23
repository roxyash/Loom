#include "ZoomGrid.h"
#include <QAbstractAnimation>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QSGGeometryNode>
#include <QSGMaterial>
#include <QSGTexture>
#include <QtQuick/private/qquickitem_p.h>
#include <QtQuick/private/qsgcontext_p.h>
#include <cmath>
#include <numbers>

static constexpr qreal spacing = 2;

class ZoomGrid::Zoom : public QAbstractAnimation {
public:
    explicit Zoom(ZoomGrid *grid) : QAbstractAnimation(grid), grid(grid) {}
    int duration() const override { return int(std::ceil(length * 1000)); }

protected:
    void updateCurrentTime(int milliseconds) override
    {
        const double time = milliseconds / 1000.0;
        const double damped = pace * std::sqrt(1 - ratio * ratio);
        grid->advance(time >= length ? 1 : 1 - std::exp(-ratio * pace * time) * (std::cos(damped * time) + ratio * pace / damped * std::sin(damped * time)));
    }

private:
    static constexpr double pace = 2 * std::numbers::pi / 0.3, ratio = 0.85;
    const double length = std::log(1000) / (ratio * pace);
    ZoomGrid *grid;
};

namespace {

struct Corner {
    float x, y, u, v, localX, localY, halfWidth, halfHeight, radius;
    quint32 color;
};

const QSGGeometry::AttributeSet &corners()
{
    static const QSGGeometry::Attribute attributes[] = {
        QSGGeometry::Attribute::create(0, 2, QSGGeometry::FloatType, true),
        QSGGeometry::Attribute::create(1, 2, QSGGeometry::FloatType),
        QSGGeometry::Attribute::create(2, 2, QSGGeometry::FloatType),
        QSGGeometry::Attribute::create(3, 3, QSGGeometry::FloatType),
        QSGGeometry::Attribute::create(4, 4, QSGGeometry::UnsignedByteType),
    };
    static const QSGGeometry::AttributeSet set = { 5, sizeof(Corner), attributes };
    return set;
}

class TileShader : public QSGMaterialShader {
public:
    TileShader()
    {
        setShaderFileName(VertexStage, ":/shaders/tile.vert.qsb");
        setShaderFileName(FragmentStage, ":/shaders/tile.frag.qsb");
    }

    bool updateUniformData(RenderState &state, QSGMaterial *, QSGMaterial *) override
    {
        if (state.isMatrixDirty()) {
            const QMatrix4x4 matrix = state.combinedMatrix();
            std::memcpy(state.uniformData()->data(), matrix.constData(), 64);
        }
        if (state.isOpacityDirty()) {
            const float opacity = state.opacity();
            std::memcpy(state.uniformData()->data() + 64, &opacity, 4);
        }
        return state.isMatrixDirty() || state.isOpacityDirty();
    }

    void updateSampledImage(RenderState &state, int, QSGTexture **texture, QSGMaterial *next, QSGMaterial *) override;
};

class TileMaterial : public QSGMaterial {
public:
    TileMaterial() { setFlag(Blending); }
    QSGMaterialType *type() const override
    {
        static QSGMaterialType kind;
        return &kind;
    }
    QSGMaterialShader *createShader(QSGRendererInterface::RenderMode) const override { return new TileShader; }
    int compare(const QSGMaterial *other) const override
    {
        const auto mine = texture->comparisonKey(), theirs = static_cast<const TileMaterial *>(other)->texture->comparisonKey();
        return mine < theirs ? -1 : mine > theirs;
    }
    QSGTexture *texture = nullptr;
};

void TileShader::updateSampledImage(RenderState &state, int, QSGTexture **texture, QSGMaterial *next, QSGMaterial *)
{
    auto *wanted = static_cast<TileMaterial *>(next)->texture;
    wanted->setFiltering(QSGTexture::Linear);
    wanted->commitTextureOperations(state.rhi(), state.resourceUpdateBatch());
    *texture = wanted;
}

class TileNode : public QSGGeometryNode {
public:
    TileNode() : geometry(corners(), 4)
    {
        geometry.setDrawingMode(QSGGeometry::DrawTriangleStrip);
        setGeometry(&geometry);
        setMaterial(&material);
    }

    void show(const QRectF &tile, qreal side, qreal radius, QSGTexture *texture, const QColor &tint, bool isPicture)
    {
        const QRectF frame(QPointF(std::round(tile.left()), std::round(tile.top())), QPointF(std::round(tile.right()), std::round(tile.bottom())));
        const QRectF picture(tile.topLeft(), QSizeF(side, side)), seen = frame.intersected(QRectF(QPointF(std::round(picture.left()), std::round(picture.top())), QPointF(std::round(picture.right()), std::round(picture.bottom()))));
        const QRectF part = texture->normalizedTextureSubRect();
        const quint32 color = isPicture ? 0xffffffff : quint32(tint.red()) | quint32(tint.green()) << 8 | quint32(tint.blue()) << 16 | 0xff000000;
        Corner made[4];
        for (int i = 0; i < 4; i++) {
            const QPointF at(i & 2 ? seen.right() : seen.left(), i & 1 ? seen.bottom() : seen.top());
            made[i] = { float(at.x()), float(at.y()), float(part.x() + (at.x() - picture.x()) / side * part.width()), float(part.y() + (at.y() - picture.y()) / side * part.height()),
                        float(at.x() - frame.center().x()), float(at.y() - frame.center().y()), float(frame.width() / 2), float(frame.height() / 2), float(radius), color };
        }
        if (std::memcmp(made, geometry.vertexData(), sizeof made)) {
            std::memcpy(geometry.vertexData(), made, sizeof made);
            markDirty(DirtyGeometry);
        }
        if (material.texture != texture) {
            material.texture = texture;
            markDirty(DirtyMaterial);
        }
    }

private:
    QSGGeometry geometry;
    TileMaterial material;
};

class GridNode : public QSGNode {
public:
    explicit GridNode(QQuickWindow *window)
    {
        QImage pixel(1, 1, QImage::Format_RGBA8888_Premultiplied);
        pixel.fill(Qt::white);
        blank.reset(window->createTextureFromImage(pixel));
    }
    std::unique_ptr<QSGTexture> blank;
};

}

ZoomGrid::ZoomGrid(QQuickItem *parent) : QQuickItem(parent), zoom(new Zoom(this)) { setFlag(ItemHasContents); }

ZoomGrid::~ZoomGrid() = default;

void ZoomGrid::setModel(QAbstractItemModel *model)
{
    tiles = qobject_cast<GridModel *>(model);
    measure();
    polish();
    emit changed();
}

QRectF ZoomGrid::place(int index) const
{
    const qreal side = cell(), pitch = side + spacing;
    return { index % columns * pitch, index / columns * pitch, side, side };
}

QRectF ZoomGrid::shown(const Tile &tile) const
{
    if (share == 1) return tile.to;
    const auto mix = [this](qreal from, qreal to) { return from + (to - from) * share; };
    const qreal side = std::max(0.0, mix(tile.from.width(), tile.to.width()));
    const QPointF from = tile.from.center(), to = tile.to.center();
    return { mix(from.x(), to.x()) - side / 2, mix(from.y(), to.y()) - side / 2, side, side };
}

void ZoomGrid::measure()
{
    if (!tiles || columns < 1 || width() <= 0) return;
    const int rows = (tiles->tileCount() + columns - 1) / columns;
    setHeight(rows * (cell() + spacing) - spacing);
}

void ZoomGrid::setColumns(int count)
{
    if (count == columns || count < 1) return;
    if (columns < 1 || !tiles || width() <= 0) {
        columns = count;
        radiusFrom = radiusTo = count < 9 ? 8 : 2;
        measure();
        polish();
        return emit changed();
    }
    const int first = int(viewTop / (cell() + spacing)) * columns;
    const qreal ahead = place(first).top() - viewTop;
    const qreal corner = radius();
    for (auto &tile : live) tile.from = shown(tile);
    columns = count;
    for (auto &tile : live) tile.to = place(tile.index);
    radiusFrom = corner;
    radiusTo = count < 9 ? 8 : 2;
    zoom->stop();
    share = 0;
    zoom->start();
    measure();
    if (viewTop > 0.5) emit anchored(qBound(0.0, place(first).top() - ahead, qMax(0.0, height() - viewHeight)));
    polish();
    emit changed();
}

void ZoomGrid::setTop(qreal value)
{
    if (value == viewTop) return;
    viewTop = value;
    polish();
    emit topChanged();
}

void ZoomGrid::setViewHeight(qreal value)
{
    if (value == viewHeight) return;
    viewHeight = value;
    polish();
    emit changed();
}

void ZoomGrid::geometryChange(const QRectF &now, const QRectF &before)
{
    QQuickItem::geometryChange(now, before);
    if (now.width() == before.width()) return;
    measure();
    for (auto &tile : live) tile.from = tile.to = place(tile.index);
    polish();
}

void ZoomGrid::advance(qreal progress)
{
    share = progress;
    polish();
}

void ZoomGrid::take(Tile &tile, int index)
{
    tile.index = index;
    tile.from = tile.to = place(index);
    if (!tiles->video(index) || !badge) return;
    if (spares.empty()) {
        tile.badge = qobject_cast<QQuickItem *>(badge->create(qmlContext(this)));
        tile.badge->setParentItem(this);
    } else {
        tile.badge = spares.back();
        spares.pop_back();
        tile.badge->setVisible(true);
    }
    tile.badge->setProperty("text", tiles->duration(index));
}

void ZoomGrid::release(Tile &tile)
{
    if (!tile.badge) return;
    tile.badge->setVisible(false);
    spares.push_back(tile.badge);
    tile.badge = nullptr;
}

void ZoomGrid::populate()
{
    const qreal pitch = cell() + spacing;
    const int count = tiles->tileCount();
    const int first = qBound(0, int(viewTop / pitch) * columns, count);
    const int last = qBound(first, (int((viewTop + viewHeight) / pitch) + 1) * columns, count);
    if (!live.empty() && live.front().index == first && live.back().index == last - 1) return;
    std::vector<Tile> next(last - first);
    for (auto &tile : live) {
        if (tile.index >= first && tile.index < last) next[tile.index - first] = tile;
        else release(tile);
    }
    for (int i = 0; i < int(next.size()); i++)
        if (next[i].index < 0) take(next[i], first + i);
    live = std::move(next);
}

void ZoomGrid::updatePolish()
{
    if (!tiles || columns < 1 || width() <= 0 || viewHeight <= 0) return;
    populate();
    const int side = int(cell());
    for (auto &tile : live) {
        auto &picture = pictures[pictureKey(tile.index)];
        if (!picture) {
            picture = std::make_shared<QQuickPixmap>();
            picture->load(qmlEngine(this), QUrl(QStringLiteral("image://photo/%1").arg(tiles->photo(tile.index))), QRect(), QSize(side, side), QQuickPixmap::Asynchronous | QQuickPixmap::Cache);
            if (picture->isLoading()) picture->connectFinished(this, SLOT(pictureLoaded()));
        }
        if (!tile.badge) continue;
        const QPointF corner = shown(tile).topLeft() + QPointF(cell(), cell());
        tile.badge->setPosition(corner - QPointF(tile.badge->width() + 5, tile.badge->height() + 5));
    }
    update();
}

void ZoomGrid::pictureLoaded() { update(); }

QSGNode *ZoomGrid::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    auto *root = static_cast<GridNode *>(old);
    if (!root) root = new GridNode(window());
    auto *context = QQuickItemPrivate::get(this)->sceneGraphRenderContext();
    while (root->childCount() > int(live.size())) {
        auto *extra = root->lastChild();
        root->removeChildNode(extra);
        delete extra;
    }
    while (root->childCount() < int(live.size())) {
        auto *made = new TileNode;
        made->setFlag(QSGNode::OwnedByParent);
        root->appendChildNode(made);
    }
    const qreal side = columns > 0 ? cell() : 0, corner = radius();
    auto *node = static_cast<TileNode *>(root->firstChild());
    for (const auto &tile : live) {
        const auto picture = pictures.value(pictureKey(tile.index));
        const bool isReady = picture && picture->isReady();
        auto *texture = isReady ? context->textureForFactory(picture->textureFactory(), window()) : root->blank.get();
        node->show(shown(tile), side, corner, texture, isReady ? QColor() : tiles->fallback(tile.index), isReady);
        node = static_cast<TileNode *>(node->nextSibling());
    }
    return root;
}
