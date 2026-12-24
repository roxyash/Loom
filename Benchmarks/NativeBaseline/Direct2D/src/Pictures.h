#pragma once
#include "Graphics.h"
#include <condition_variable>
#include <deque>
#include <mutex>
#include <thread>

class Pictures {
public:
    static constexpr int photos = 48, stickers = 12, frames = 60, side = 152, columns = 10;

    Pictures(Graphics &graphics, const std::wstring &folder);
    ~Pictures();

    ID2D1Bitmap1 *photo(int number, int width);
    void forget(int number, int width) { ready.erase(key(number % photos, width)); }
    std::vector<unsigned long long> deliver();
    static unsigned long long key(int number, int width) { return static_cast<unsigned long long>(number) << 32 | unsigned(width); }
    const Surface &sheet(int number);
    ID2D1Bitmap1 *wallpaper();
    void release();

private:
    struct Ready {
        unsigned long long key;
        int width;
        std::vector<BYTE> pixels;
    };
    struct Mapped {
        const BYTE *bytes = nullptr;
        size_t size = 0;
    };

    Mapped map(const std::wstring &name);
    void work();
    ComPtr<ID2D1Bitmap1> upload(const BYTE *pixels, int width, int height);

    Graphics &graphics;
    std::wstring folder;
    std::vector<Mapped> originals;
    std::map<unsigned long long, ComPtr<ID2D1Bitmap1>> ready;
    std::vector<Surface> sheets;
    ComPtr<ID2D1Bitmap1> background;

    std::mutex lock;
    std::condition_variable wake;
    std::deque<unsigned long long> wanted;
    std::vector<Ready> done;
    bool stopping = false;
    std::thread worker;
};
