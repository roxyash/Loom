#pragma once
#include "Models.h"
#include <QAnimationDriver>
#include <QHash>
#include <QQuickItem>
#include <QtQml/qqmlregistration.h>
#include <QtQuick/private/qquickpixmapcache_p.h>
#include <memory>

class ZoomGrid : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QAbstractItemModel *model READ model WRITE setModel NOTIFY changed)
    Q_PROPERTY(int columns READ columnCount WRITE setColumns NOTIFY changed)
    Q_PROPERTY(qreal viewTop READ top WRITE setTop NOTIFY topChanged)
    Q_PROPERTY(qreal viewHeight READ viewSpan WRITE setViewHeight NOTIFY changed)
public:
    explicit ZoomGrid(QQuickItem *parent = nullptr);
    ~ZoomGrid() override;
    QAbstractItemModel *model() const { return tiles; }
    void setModel(QAbstractItemModel *model);
    int columnCount() const { return columns; }
    void setColumns(int count);
    qreal top() const { return viewTop; }
    void setTop(qreal value);
    qreal viewSpan() const { return viewHeight; }
    void setViewHeight(qreal value);

signals:
    void changed();
    void topChanged();
    void anchored(qreal top);

protected:
    void geometryChange(const QRectF &now, const QRectF &before) override;
    void updatePolish() override;
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private slots:
    void pictureLoaded();

private:
    struct Tile {
        int index = -1;
        QRectF from, to;
        int picture = -1;
    };

    struct Kept {
        std::shared_ptr<QQuickPixmap> pixmap;
        quint64 used = 0;
    };

    class Zoom;

    qreal cell(int count) const { return (width() - 2 * (count - 1)) / count; }
    qreal cell() const { return cell(columns); }
    QRectF place(int index, int count) const;
    QRectF place(int index) const { return place(index, columns); }
    QRectF start(int index) const { return share != 1 && index >= flyingFrom && index < flyingTo ? place(index, columnsFrom).translated(0, shift) : place(index); }
    QRectF shown(const Tile &tile) const;
    qreal radius() const { return radiusFrom + (radiusTo - radiusFrom) * share; }
    int pictureKey(int index) const { return tiles->photo(index) << 11 | int(cell()); }
    bool isSeen(const QRectF &frame) const { return frame.bottom() > viewTop && frame.top() < viewTop + viewHeight && frame.right() > 0 && frame.left() < width(); }
    static qsizetype bytes(int key) { return qsizetype(key & 2047) * (key & 2047) * 4; }
    void load();
    void populate();
    void trim();
    void measure();
    void advance(qreal progress);

    GridModel *tiles = nullptr;
    static constexpr qreal builtAhead = 0.5, keptAhead = 2.5;
    int columns = 0, columnsFrom = 0, loadedFrom = 0, loadedTo = 0, flyingFrom = 0, flyingTo = 0;
    qreal viewTop = 0, viewHeight = 0, shift = 0;
    qreal share = 1, radiusFrom = 8, radiusTo = 8;
    std::vector<Tile> live, leaving;
    static constexpr qsizetype limit = 64 << 20;
    QHash<int, Kept> pictures;
    qsizetype keptBytes = 0;
    quint64 turn = 0;
    Zoom *zoom = nullptr;
};
