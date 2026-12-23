#pragma once
#include "Pictures.h"
#include <QQuickItem>

class QSGTexture;

class StickerSheets : public QObject {
    Q_OBJECT
    Q_PROPERTY(int frame READ frame NOTIFY frameChanged)
public:
    static StickerSheets *shared();
    void setPictures(std::shared_ptr<Pictures> pictures) { this->pictures = std::move(pictures); }
    int frame() const { return shownFrame; }
    void show(int frame);
    QSGTexture *texture(int sheet, QQuickWindow *window);

signals:
    void frameChanged();

private:
    std::shared_ptr<Pictures> pictures;
    std::vector<std::shared_ptr<QSGTexture>> textures;
    int shownFrame = 0;
};

class Sticker : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int number MEMBER number WRITE setNumber NOTIFY numberChanged)
public:
    explicit Sticker(QQuickItem *parent = nullptr);
    void setNumber(int value);

signals:
    void numberChanged();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void follow();
    int number = 0;
    QMetaObject::Connection connection;
};
