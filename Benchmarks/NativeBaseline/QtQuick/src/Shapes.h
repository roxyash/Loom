#pragma once
#include <QColor>
#include <QQuickItem>
#include <QtQml/qqmlregistration.h>

class Waveform : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVector<float> peaks MEMBER peaks WRITE setPeaks NOTIFY changed)
    Q_PROPERTY(qreal played MEMBER played WRITE setPlayed NOTIFY changed)
    Q_PROPERTY(QColor color MEMBER color WRITE setColor NOTIFY changed)
    Q_PROPERTY(QColor playedColor MEMBER playedColor WRITE setPlayedColor NOTIFY changed)
public:
    explicit Waveform(QQuickItem *parent = nullptr) : QQuickItem(parent) { setFlag(ItemHasContents); }
    void setPeaks(const QVector<float> &value) { change(peaks, value); }
    void setPlayed(qreal value) { change(played, value); }
    void setColor(const QColor &value) { change(color, value); }
    void setPlayedColor(const QColor &value) { change(playedColor, value); }

signals:
    void changed();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    template <typename T> void change(T &field, const T &value)
    {
        if (field == value) return;
        field = value;
        emit changed();
        update();
    }
    QVector<float> peaks;
    qreal played = 0;
    QColor color, playedColor;
};

class ProgressRing : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(qreal progress MEMBER progress WRITE setProgress NOTIFY changed)
    Q_PROPERTY(QColor color MEMBER color NOTIFY changed)
public:
    explicit ProgressRing(QQuickItem *parent = nullptr) : QQuickItem(parent) { setFlag(ItemHasContents); }
    void setProgress(qreal value)
    {
        if (value == progress) return;
        progress = value;
        emit changed();
        update();
    }

signals:
    void changed();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    qreal progress = 0;
    QColor color = Qt::white;
};

class SpoilerDust : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVector<QRectF> areas MEMBER areas WRITE setAreas NOTIFY changed)
    Q_PROPERTY(qreal time MEMBER time WRITE setTime NOTIFY changed)
    Q_PROPERTY(QColor color MEMBER color NOTIFY changed)
public:
    explicit SpoilerDust(QQuickItem *parent = nullptr) : QQuickItem(parent) { setFlag(ItemHasContents); }
    void setAreas(const QVector<QRectF> &value)
    {
        areas = value;
        emit changed();
        update();
    }
    void setTime(qreal value)
    {
        const bool isNewFrame = int(value * 30) != int(time * 30);
        time = value;
        if (isNewFrame) update();
    }

signals:
    void changed();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    QVector<QRectF> areas;
    qreal time = 0;
    QColor color;
};
