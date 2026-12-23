#include "Sticker.h"
#include <QQuickWindow>
#include <QSGImageNode>
#include <QSGTexture>

StickerSheets *StickerSheets::shared()
{
    static auto *sheets = new StickerSheets;
    return sheets;
}

void StickerSheets::show(int frame)
{
    if (frame == shownFrame) return;
    shownFrame = frame;
    emit frameChanged();
}

QSGTexture *StickerSheets::texture(int sheet, QQuickWindow *window)
{
    if (textures.empty()) {
        for (int i = 0; i < Pictures::stickers; i++) textures.emplace_back(window->createTextureFromImage(pictures->sheet(i)));
        pictures->releaseSheets();
        QObject::connect(window, &QQuickWindow::sceneGraphInvalidated, this, [this] { textures.clear(); }, Qt::DirectConnection);
    }
    return textures[sheet].get();
}

Sticker::Sticker(QQuickItem *parent) : QQuickItem(parent) { setFlag(ItemHasContents); }

void Sticker::setNumber(int value)
{
    if (value == number) return;
    number = value;
    emit numberChanged();
    update();
}

void Sticker::follow()
{
    QObject::disconnect(connection);
    if (window() && isVisible()) connection = connect(StickerSheets::shared(), &StickerSheets::frameChanged, this, &QQuickItem::update);
}

void Sticker::itemChange(ItemChange change, const ItemChangeData &data)
{
    if (change == ItemSceneChange || change == ItemVisibleHasChanged) follow();
    QQuickItem::itemChange(change, data);
}

QSGNode *Sticker::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    auto *node = static_cast<QSGImageNode *>(old);
    if (!node) {
        node = window()->createImageNode();
        node->setFiltering(QSGTexture::Linear);
        node->setOwnsTexture(false);
    }
    auto *sheets = StickerSheets::shared();
    auto *texture = sheets->texture(number % Pictures::stickers, window());
    if (node->texture() != texture) node->setTexture(texture);
    const int frame = (sheets->frame() + number) % Pictures::frames;
    node->setSourceRect(frame % Pictures::columns * Pictures::side, frame / Pictures::columns * Pictures::side, Pictures::side, Pictures::side);
    node->setRect(boundingRect());
    return node;
}
