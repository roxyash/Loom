#pragma once
#include "Models.h"
#include <QAnimationDriver>
#include <QHash>
#include <QQmlComponent>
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
    Q_PROPERTY(QQmlComponent *badge MEMBER badge NOTIFY changed)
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
        QQuickItem *badge = nullptr;
    };

    class Zoom;

    qreal cell() const { return (width() - 2 * (columns - 1)) / columns; }
    QRectF place(int index) const;
    QRectF shown(const Tile &tile) const;
    qreal radius() const { return radiusFrom + (radiusTo - radiusFrom) * share; }
    int pictureKey(int index) const { return tiles->photo(index) << 11 | int(cell()); }
    void populate();
    void measure();
    void advance(qreal progress);
    void take(Tile &tile, int index);
    void release(Tile &tile);

    GridModel *tiles = nullptr;
    int columns = 0;
    qreal viewTop = 0, viewHeight = 0;
    qreal share = 1, radiusFrom = 8, radiusTo = 8;
    std::vector<Tile> live;
    std::vector<QQuickItem *> spares;
    QHash<int, std::shared_ptr<QQuickPixmap>> pictures;
    QQmlComponent *badge = nullptr;
    Zoom *zoom = nullptr;
};
