#pragma once
#include <QColor>
#include <QQuickItem>
#include <QTextLayout>
#include <QtQml/qqmlregistration.h>

struct Formatted {
    Q_GADGET
    QML_VALUE_TYPE(formatted)
public:
    enum Style : quint8 { Bold = 1, Italic = 2, Code = 4, Link = 8, Spoiler = 16, Match = 32, Strong = 64 };
    struct Run {
        int start, length;
        quint8 style;
        bool operator==(const Run &) const = default;
    };
    QString text;
    QVector<Run> runs;
    bool operator==(const Formatted &) const = default;

    static Formatted matching(const QString &text, const QString &lower, const QString &query);
    static Formatted markdown(const QString &source);
};
Q_DECLARE_METATYPE(Formatted)

class FormattedText : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(Formatted content READ content WRITE setContent NOTIFY contentChanged)
    Q_PROPERTY(qreal pixelSize MEMBER pixelSize WRITE setPixelSize NOTIFY styleChanged)
    Q_PROPERTY(int weight MEMBER weight WRITE setWeight NOTIFY styleChanged)
    Q_PROPERTY(QColor color MEMBER color WRITE setColor NOTIFY styleChanged)
    Q_PROPERTY(QColor accent MEMBER accent WRITE setAccent NOTIFY styleChanged)
    Q_PROPERTY(int maximumLines MEMBER maximumLines WRITE setMaximumLines NOTIFY styleChanged)
    Q_PROPERTY(QVector<QRectF> spoilers READ spoilers NOTIFY arranged)
    Q_PROPERTY(qreal maximumWidth MEMBER maximumWidth WRITE setMaximumWidth NOTIFY styleChanged)
public:
    explicit FormattedText(QQuickItem *parent = nullptr);
    Formatted content() const { return shown; }
    void setContent(const Formatted &value);
    void setPixelSize(qreal value);
    void setWeight(int value);
    void setColor(const QColor &value);
    void setAccent(const QColor &value);
    void setMaximumLines(int value);
    void setMaximumWidth(qreal value);
    QVector<QRectF> spoilers() const { return hidden; }

signals:
    void arranged();
    void contentChanged();
    void styleChanged();

protected:
    void componentComplete() override;
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    void arrange();
    void apply(int length);
    Formatted shown;
    QTextLayout layout;
    qreal pixelSize = 14, maximumWidth = 0;
    QColor color = Qt::black, accent = QColor(0x24, 0x81, 0xcc);
    int maximumLines = 0, weight = QFont::Normal;
    QVector<QRectF> hidden;
    bool isStale = true;
};
