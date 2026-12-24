#include "Pictures.h"
#include <QDir>
#include <QFile>
#include <QQuickTextureFactory>
#include <QRunnable>
#include <cstring>

static QByteArray read(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) qFatal("cannot read %s", qPrintable(path));
    return file.readAll();
}

Pictures::Pictures(const QString &folder, bool hasStickers)
{
    const QDir base(folder);
    for (int number = 0; number < photos; number++) {
        const auto bytes = read(base.filePath(QString("photo-%1.rgba").arg(number)));
        QImage image(512, 512, QImage::Format_RGBA8888_Premultiplied);
        std::memcpy(image.bits(), bytes.constData(), image.sizeInBytes());
        originals.push_back(std::move(image));
    }
    for (int number = 0; hasStickers && number < stickers; number++) {
        const auto bytes = read(base.filePath(QString("sticker-%1.rgba").arg(number)));
        QImage sheet(side * columns, side * (frames / columns), QImage::Format_RGBA8888_Premultiplied);
        for (int frame = 0; frame < frames; frame++) {
            for (int row = 0; row < side; row++) {
                std::memcpy(sheet.scanLine(frame / columns * side + row) + frame % columns * side * 4, bytes.constData() + (frame * side + row) * side * 4, side * 4);
            }
        }
        sheets.push_back(std::move(sheet));
    }
    const auto names = base.entryList({ "wallpaper-*.bgra" });
    if (names.isEmpty()) qFatal("no wallpaper in %s", qPrintable(folder));
    const auto parts = names.first().mid(10).chopped(5).split('x');
    const auto bytes = read(base.filePath(names.first()));
    background = QImage(reinterpret_cast<const uchar *>(bytes.constData()), parts[0].toInt(), parts[1].toInt(), QImage::Format_RGB32).copy();
}

QImage Pictures::photo(int number, int width) const
{
    const QImage &original = originals[number % photos];
    if (width == original.width()) return original;
    struct Place {
        int low, high, share;
    };
    std::vector<Place> places(width);
    const double step = double(original.width()) / width;
    for (int i = 0; i < width; i++) {
        const double at = qBound(0.0, (i + 0.5) * step - 0.5, double(original.width() - 1));
        const int low = int(at);
        places[i] = { low, qMin(original.width() - 1, low + 1), int((at - low) * 256) };
    }
    QImage made(width, width, original.format());
    for (int y = 0; y < width; y++) {
        const auto row = places[y];
        const uchar *top = original.constScanLine(row.low), *bottom = original.constScanLine(row.high);
        uchar *line = made.scanLine(y);
        for (int x = 0; x < width; x++) {
            const auto column = places[x];
            for (int channel = 0; channel < 4; channel++) {
                const auto value = [&](const uchar *from) { return from[column.low * 4 + channel] * (256 - column.share) + from[column.high * 4 + channel] * column.share; };
                line[x * 4 + channel] = uchar((value(top) * (256 - row.share) + value(bottom) * row.share) >> 16);
            }
        }
    }
    return made;
}

namespace {

class PhotoResponse : public QQuickImageResponse, public QRunnable {
public:
    PhotoResponse(std::shared_ptr<const Pictures> pictures, int number, int width) : pictures(std::move(pictures)), number(number), width(width) { setAutoDelete(false); }

    QQuickTextureFactory *textureFactory() const override { return QQuickTextureFactory::textureFactoryForImage(image); }

    void run() override
    {
        image = pictures->photo(number, width);
        emit finished();
    }

private:
    std::shared_ptr<const Pictures> pictures;
    int number, width;
    QImage image;
};

}

PhotoProvider::PhotoProvider(std::shared_ptr<const Pictures> pictures) : pictures(std::move(pictures)) { pool.setMaxThreadCount(1); }

PhotoProvider::~PhotoProvider() { pool.waitForDone(); }

QQuickImageResponse *PhotoProvider::requestImageResponse(const QString &id, const QSize &size)
{
    auto *response = new PhotoResponse(pictures, id.toInt(), qBound(1, size.width(), 1024));
    pool.start(response);
    return response;
}
