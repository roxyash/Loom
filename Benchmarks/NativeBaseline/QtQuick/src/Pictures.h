#pragma once
#include <QImage>
#include <QQuickAsyncImageProvider>
#include <QThreadPool>
#include <memory>
#include <vector>

class Pictures {
public:
    static constexpr int photos = 48, stickers = 12, frames = 60, side = 152, columns = 10;

    Pictures(const QString &folder, bool hasStickers);

    QImage photo(int number, int width) const;
    const QImage &sheet(int number) const { return sheets[number % stickers]; }
    const QImage &wallpaper() const { return background; }
    void releaseSheets() { sheets.clear(); }

private:
    std::vector<QImage> originals, sheets;
    QImage background;
};

class PhotoProvider : public QQuickAsyncImageProvider {
public:
    explicit PhotoProvider(std::shared_ptr<const Pictures> pictures);
    ~PhotoProvider() override;
    QQuickImageResponse *requestImageResponse(const QString &id, const QSize &size) override;

private:
    std::shared_ptr<const Pictures> pictures;
    QThreadPool pool;
};

class WallpaperProvider : public QQuickImageProvider {
public:
    explicit WallpaperProvider(std::shared_ptr<const Pictures> pictures) : QQuickImageProvider(QQuickImageProvider::Image), pictures(std::move(pictures)) {}
    QImage requestImage(const QString &, QSize *size, const QSize &) override
    {
        *size = pictures->wallpaper().size();
        return pictures->wallpaper();
    }

private:
    std::shared_ptr<const Pictures> pictures;
};
