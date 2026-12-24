#pragma once
#include "FormattedText.h"
#include <memory>
#include <vector>

class StreamedText : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(Formatted content READ content WRITE setContent NOTIFY contentChanged)
    Q_PROPERTY(qreal pixelSize MEMBER pixelSize NOTIFY styleChanged)
    Q_PROPERTY(QColor color MEMBER color NOTIFY styleChanged)
    Q_PROPERTY(QColor accent MEMBER accent NOTIFY styleChanged)
    Q_PROPERTY(qreal maximumWidth MEMBER maximumWidth NOTIFY styleChanged)
    Q_PROPERTY(qreal visibleTop MEMBER visibleTop WRITE setVisibleTop NOTIFY visibleChanged)
    Q_PROPERTY(qreal visibleBottom MEMBER visibleBottom WRITE setVisibleBottom NOTIFY visibleChanged)
public:
    explicit StreamedText(QQuickItem *parent = nullptr) : QQuickItem(parent) {}
    ~StreamedText() override;
    Formatted content() const { return shown; }
    void setContent(const Formatted &value);
    void setVisibleTop(qreal value);
    void setVisibleBottom(qreal value);

signals:
    void contentChanged();
    void styleChanged();
    void visibleChanged();

protected:
    void componentComplete() override;

private:
    class Part;
    int settledParts(const Formatted &next) const;
    void arrange(int kept);
    void cull();

    Formatted shown;
    std::vector<Part *> parts;
    qreal pixelSize = 14, maximumWidth = 0, visibleTop = 0, visibleBottom = 0;
    QColor color = Qt::black, accent = QColor(0x24, 0x81, 0xcc);
};
