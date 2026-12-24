#include "Pictures.h"
#include <cwchar>
#include <stdexcept>
#include <wincodec.h>

Pictures::Pictures(Graphics &graphics, const std::wstring &folder) : graphics(graphics), folder(folder) {
    for (int number = 0; number < photos; number++) originals.push_back(map(L"photo-" + std::to_wstring(number) + L".rgba"));
    sheets.resize(stickers);
    worker = std::thread([this] { work(); });
}

Pictures::~Pictures() {
    {
        std::lock_guard guard(lock);
        stopping = true;
    }
    wake.notify_one();
    worker.join();
    release();
    for (auto &original : originals)
        if (original.bytes) UnmapViewOfFile(original.bytes);
}

Pictures::Mapped Pictures::map(const std::wstring &name) {
    const std::wstring path = folder + L"\\" + name;
    HANDLE file = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
    if (file == INVALID_HANDLE_VALUE) throw std::runtime_error("cannot read a picture");
    LARGE_INTEGER size {};
    GetFileSizeEx(file, &size);
    HANDLE mapping = CreateFileMappingW(file, nullptr, PAGE_READONLY, 0, 0, nullptr);
    Mapped made { mapping ? static_cast<const BYTE *>(MapViewOfFile(mapping, FILE_MAP_READ, 0, 0, 0)) : nullptr, size_t(size.QuadPart) };
    if (mapping) CloseHandle(mapping);
    CloseHandle(file);
    if (!made.bytes) throw std::runtime_error("cannot map a picture");
    return made;
}

void Pictures::work() {
    check(CoInitializeEx(nullptr, COINIT_MULTITHREADED), "CoInitializeEx");
    {
        ComPtr<IWICImagingFactory> factory;
        check(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&factory)), "WIC");
        for (;;) {
            unsigned long long next;
            {
                std::unique_lock guard(lock);
                wake.wait(guard, [this] { return stopping || !wanted.empty(); });
                if (stopping) break;
                next = wanted.front();
                wanted.pop_front();
            }
            const int number = int(next >> 32), width = int(next & 0xffffffff);
            const auto &original = originals[number % photos];
            ComPtr<IWICBitmap> source;
            ComPtr<IWICFormatConverter> converted;
            ComPtr<IWICBitmapScaler> scaled;
            check(factory->CreateBitmapFromMemory(512, 512, GUID_WICPixelFormat32bppPRGBA, 512 * 4, UINT(original.size), const_cast<BYTE *>(original.bytes), &source), "CreateBitmapFromMemory");
            check(factory->CreateFormatConverter(&converted), "CreateFormatConverter");
            check(converted->Initialize(source.Get(), GUID_WICPixelFormat32bppPBGRA, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom), "Initialize");
            check(factory->CreateBitmapScaler(&scaled), "CreateBitmapScaler");
            check(scaled->Initialize(converted.Get(), UINT(width), UINT(width), WICBitmapInterpolationModeLinear), "Scale");
            Ready made { next, width, std::vector<BYTE>(size_t(width) * width * 4) };
            check(scaled->CopyPixels(nullptr, UINT(width * 4), UINT(made.pixels.size()), made.pixels.data()), "CopyPixels");
            std::lock_guard guard(lock);
            done.push_back(std::move(made));
        }
    }
    CoUninitialize();
}

ComPtr<ID2D1Bitmap1> Pictures::upload(const BYTE *pixels, int width, int height) {
    ComPtr<ID2D1Bitmap1> made;
    const auto format = D2D1::BitmapProperties1(D2D1_BITMAP_OPTIONS_NONE, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_PREMULTIPLIED));
    check(graphics.resources->CreateBitmap(D2D1::SizeU(width, height), pixels, UINT32(width * 4), format, &made), "CreateBitmap");
    return made;
}

ID2D1Bitmap1 *Pictures::photo(int number, int width) {
    width = std::clamp(width, 1, 1024);
    const auto wantedKey = key(number % photos, width);
    const auto found = ready.find(wantedKey);
    if (found != ready.end()) return found->second.Get();
    ready.emplace(wantedKey, nullptr);
    {
        std::lock_guard guard(lock);
        wanted.push_back(wantedKey);
    }
    wake.notify_one();
    return nullptr;
}

std::vector<unsigned long long> Pictures::deliver() {
    std::vector<Ready> arrived;
    {
        std::lock_guard guard(lock);
        arrived.swap(done);
    }
    std::vector<unsigned long long> keys;
    for (const auto &picture : arrived) {
        ready[picture.key] = upload(picture.pixels.data(), picture.width, picture.width);
        keys.push_back(picture.key);
    }
    return keys;
}

const Surface &Pictures::sheet(int number) {
    Surface &sheet = sheets[number % stickers];
    if (sheet) return sheet;
    const auto file = map(L"sticker-" + std::to_wstring(number % stickers) + L".rgba");
    sheet = graphics.surface(side * columns, side * (frames / columns));
    std::vector<BYTE> pixels(size_t(side) * side * 4);
    std::vector<ComPtr<ID2D1Bitmap1>> strip;
    for (int frame = 0; frame < frames; frame++) {
        const BYTE *from = file.bytes + size_t(frame) * pixels.size();
        for (size_t i = 0; i < pixels.size(); i += 4) pixels[i] = from[i + 2], pixels[i + 1] = from[i + 1], pixels[i + 2] = from[i], pixels[i + 3] = from[i + 3];
        strip.push_back(upload(pixels.data(), side, side));
    }
    UnmapViewOfFile(file.bytes);
    graphics.draw(sheet, [&](Painter &painter) {
        for (int frame = 0; frame < frames; frame++) {
            const float x = float(frame % columns * side), y = float(frame / columns * side);
            painter.context->DrawBitmap(strip[frame].Get(), D2D1::RectF(x, y, x + side, y + side));
        }
    });
    strip.clear();
    graphics.settle();
    return sheet;
}

ID2D1Bitmap1 *Pictures::wallpaper() {
    if (background) return background.Get();
    WIN32_FIND_DATAW found {};
    HANDLE search = FindFirstFileW((folder + L"\\wallpaper-*.bgra").c_str(), &found);
    if (search == INVALID_HANDLE_VALUE) throw std::runtime_error("no wallpaper");
    FindClose(search);
    int width = 0, height = 0;
    if (swscanf_s(found.cFileName, L"wallpaper-%dx%d.bgra", &width, &height) != 2) throw std::runtime_error("no wallpaper size");
    const auto file = map(found.cFileName);
    background = upload(file.bytes, width, height);
    UnmapViewOfFile(file.bytes);
    return background.Get();
}

void Pictures::release() {
    ready.clear();
    for (auto &sheet : sheets) sheet = {};
    background.Reset();
    std::lock_guard guard(lock);
    wanted.clear();
    done.clear();
}
