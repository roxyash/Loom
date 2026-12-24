#pragma once
#include <d2d1_3.h>
#include <d3d11.h>
#include <dcomp.h>
#include <dwrite_3.h>
#include <windows.h>
#include <wrl/client.h>

#include <algorithm>
#include <cmath>
#include <functional>
#include <map>
#include <string>
#include <vector>

using Microsoft::WRL::ComPtr;

void check(HRESULT result, const char *what);

struct Color {
    unsigned rgb = 0;
    float alpha = 1;
    D2D1_COLOR_F value() const { return D2D1::ColorF(rgb, alpha); }
};

Color hsl(float hue, float saturation, float lightness, float alpha = 1);

namespace theme {
inline constexpr Color text { 0x000000 }, secondary { 0x8e8e93 }, accent { 0x2481cc }, background { 0xefeff3 }, surface { 0xf4f4f5 }, card { 0xffffff }, green { 0x34c759 }, white { 0xffffff },
    standIn { 0xe5e5ea, 0.6f };
}

struct Corners {
    float topLeft = 0, topRight = 0, bottomRight = 0, bottomLeft = 0;
};

class Painter {
public:
    Painter(ID2D1DeviceContext *context, class Graphics &graphics) : context(context), graphics(graphics) {}

    ID2D1SolidColorBrush *brush(Color color);
    void fill(D2D1_RECT_F rect, Color color);
    void fill(D2D1_RECT_F rect, float radius, Color color);
    void fill(D2D1_RECT_F rect, Corners corners, Color color);
    void circle(float x, float y, float radius, Color color);
    void picture(ID2D1Bitmap *bitmap, D2D1_RECT_F rect, Corners corners = {});
    void stretch(ID2D1Bitmap *bitmap, D2D1_RECT_F rect);
    void icon(D2D1_RECT_F rect, Color color = theme::standIn);
    void check(D2D1_RECT_F rect, Color color);

    ID2D1DeviceContext *context;
    Graphics &graphics;
};

class Surface {
public:
    Surface() = default;
    explicit operator bool() const { return surface != nullptr; }
    IDCompositionSurface *get() const { return surface.Get(); }
    int width = 0, height = 0;
    ComPtr<IDCompositionSurface> surface;
};

class Layer {
public:
    Layer() = default;
    explicit operator bool() const { return visual != nullptr; }
    void move(float x, float y);
    void opacity(float value);
    void transform(const D2D1_MATRIX_3X2_F &matrix);
    void clip(D2D1_RECT_F rect);
    void content(const Surface &surface);
    void add(const Layer &child);
    void remove(const Layer &child);
    void clear();

    ComPtr<IDCompositionVisual2> visual;
    Graphics *graphics = nullptr;

private:
    ComPtr<IDCompositionEffectGroup> group;
    ComPtr<IDCompositionVisual2> top;
    float x = 0, y = 0, shown = 1;
};

struct Emoji {
    ComPtr<ID2D1Bitmap1> bitmap;
    float baseline = 0;
};

class Graphics {
public:
    Graphics(HWND window, int width, int height);

    Layer layer();
    Surface surface(int width, int height);
    void recycle(Surface &&surface);
    void draw(Surface &surface, const std::function<void(Painter &)> &body, const RECT *part = nullptr);
    void commit();
    void settle();
    void trim();
    IUnknown *deviceUnknown() const { return d3d.Get(); }
    ID2D1PathGeometry *rounded(float width, float height, Corners corners);

    ComPtr<ID3D11Device> d3d;
    ComPtr<ID2D1Factory2> factory;
    ComPtr<ID2D1Device1> d2d;
    ComPtr<ID2D1DeviceContext> resources;
    ComPtr<IDCompositionDesktopDevice> composition;
    ComPtr<IDCompositionTarget> target;
    ComPtr<IDWriteFactory3> write;
    ComPtr<ID2D1SolidColorBrush> solid;
    ComPtr<ID2D1BitmapBrush1> image;
    Layer root;
    int width, height;
    bool changed = true;

    ID2D1SolidColorBrush *brush(Color color);
    std::map<std::pair<std::wstring, float>, Emoji> emoji;

private:
    std::map<unsigned long long, ComPtr<ID2D1SolidColorBrush>> brushes;
    std::map<std::pair<int, int>, std::vector<Surface>> pool;
    std::map<std::vector<float>, ComPtr<ID2D1PathGeometry>> shapes;
    int pooled = 0;
};
