#include "Graphics.h"
#include <cstdio>
#include <cstdlib>
#include <dxgi1_2.h>

void check(HRESULT result, const char *what) {
    if (SUCCEEDED(result)) return;
    std::fprintf(stderr, "%s failed: 0x%08lx\n", what, static_cast<unsigned long>(result));
    std::fflush(stderr);
    std::exit(1);
}

Color hsl(float hue, float saturation, float lightness, float alpha) {
    const float h = std::fmod(hue, 360.f) / 60, chroma = (1 - std::fabs(2 * lightness - 1)) * saturation;
    const float second = chroma * (1 - std::fabs(std::fmod(h, 2.f) - 1)), base = lightness - chroma / 2;
    const float table[6][3] = { { chroma, second, 0 }, { second, chroma, 0 }, { 0, chroma, second }, { 0, second, chroma }, { second, 0, chroma }, { chroma, 0, second } };
    const auto &parts = table[int(h) % 6];
    unsigned rgb = 0;
    for (float part : parts) rgb = rgb << 8 | unsigned(std::lround((part + base) * 255));
    return { rgb, alpha };
}

ID2D1SolidColorBrush *Painter::brush(Color color) { return graphics.brush(color); }

void Painter::fill(D2D1_RECT_F rect, Color color) { context->FillRectangle(rect, brush(color)); }

void Painter::fill(D2D1_RECT_F rect, float radius, Color color) { context->FillRoundedRectangle(D2D1::RoundedRect(rect, radius, radius), brush(color)); }

void Painter::fill(D2D1_RECT_F rect, Corners corners, Color color) {
    D2D1_MATRIX_3X2_F before;
    context->GetTransform(&before);
    context->SetTransform(D2D1::Matrix3x2F::Translation(rect.left, rect.top) * before);
    context->FillGeometry(graphics.rounded(rect.right - rect.left, rect.bottom - rect.top, corners), brush(color));
    context->SetTransform(before);
}

void Painter::circle(float x, float y, float radius, Color color) { context->FillEllipse(D2D1::Ellipse({ x, y }, radius, radius), brush(color)); }

void Painter::picture(ID2D1Bitmap *bitmap, D2D1_RECT_F rect, Corners corners) {
    const auto size = bitmap->GetSize();
    const float width = rect.right - rect.left, height = rect.bottom - rect.top, side = std::max(width, height), scale = side / size.width;
    graphics.image->SetBitmap(bitmap);
    graphics.image->SetTransform(D2D1::Matrix3x2F::Scale(scale, scale) * D2D1::Matrix3x2F::Translation((width - side) / 2, (height - side) / 2));
    D2D1_MATRIX_3X2_F before;
    context->GetTransform(&before);
    context->SetTransform(D2D1::Matrix3x2F::Translation(rect.left, rect.top) * before);
    if (corners.topLeft == 0 && corners.topRight == 0 && corners.bottomLeft == 0 && corners.bottomRight == 0) {
        context->FillRectangle(D2D1::RectF(0, 0, width, height), graphics.image.Get());
    } else if (corners.topLeft == corners.topRight && corners.topLeft == corners.bottomLeft && corners.topLeft == corners.bottomRight) {
        context->FillRoundedRectangle(D2D1::RoundedRect(D2D1::RectF(0, 0, width, height), corners.topLeft, corners.topLeft), graphics.image.Get());
    } else {
        context->FillGeometry(graphics.rounded(width, height, corners), graphics.image.Get());
    }
    context->SetTransform(before);
}

void Painter::stretch(ID2D1Bitmap *bitmap, D2D1_RECT_F rect) { context->DrawBitmap(bitmap, rect, 1, D2D1_BITMAP_INTERPOLATION_MODE_LINEAR); }

void Painter::icon(D2D1_RECT_F rect, Color color) { fill(rect, color); }

void Painter::check(D2D1_RECT_F rect, Color color) {
    const float width = rect.right - rect.left, height = rect.bottom - rect.top, stroke = std::max(1.2f, width / 7);
    const D2D1_POINT_2F a { rect.left + width * 0.12f, rect.top + height * 0.52f }, b { rect.left + width * 0.4f, rect.top + height * 0.8f },
        c { rect.left + width * 0.9f, rect.top + height * 0.22f };
    context->DrawLine(a, b, brush(color), stroke);
    context->DrawLine(b, c, brush(color), stroke);
}

void Layer::move(float nextX, float nextY) {
    if (nextX != x) visual->SetOffsetX(x = nextX), graphics->changed = true;
    if (nextY != y) visual->SetOffsetY(y = nextY), graphics->changed = true;
}

void Layer::opacity(float value) {
    if (value == shown) return;
    if (!group) {
        check(graphics->composition->CreateEffectGroup(&group), "CreateEffectGroup");
        visual->SetEffect(group.Get());
    }
    group->SetOpacity(shown = value);
    graphics->changed = true;
}

void Layer::transform(const D2D1_MATRIX_3X2_F &matrix) {
    visual->SetTransform(matrix);
    graphics->changed = true;
}

void Layer::clip(D2D1_RECT_F rect) {
    visual->SetClip(rect);
    graphics->changed = true;
}

void Layer::content(const Surface &surface) {
    visual->SetContent(surface.get());
    graphics->changed = true;
}

void Layer::add(const Layer &child) {
    check(visual->AddVisual(child.visual.Get(), TRUE, top.Get()), "AddVisual");
    top = child.visual;
    graphics->changed = true;
}

void Layer::remove(const Layer &child) {
    if (top == child.visual) top.Reset();
    visual->RemoveVisual(child.visual.Get());
    graphics->changed = true;
}

void Layer::clear() {
    top.Reset();
    visual->RemoveAllVisuals();
    graphics->changed = true;
}

Graphics::Graphics(HWND window, int width, int height) : width(width), height(height) {
    const UINT flags = D3D11_CREATE_DEVICE_BGRA_SUPPORT;
    HRESULT made = D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, flags, nullptr, 0, D3D11_SDK_VERSION, &d3d, nullptr, nullptr);
    if (FAILED(made)) made = D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_WARP, nullptr, flags, nullptr, 0, D3D11_SDK_VERSION, &d3d, nullptr, nullptr);
    check(made, "D3D11CreateDevice");
    ComPtr<IDXGIDevice> dxgi;
    check(d3d.As(&dxgi), "IDXGIDevice");
    D2D1_FACTORY_OPTIONS options {};
    check(D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, __uuidof(ID2D1Factory2), &options, reinterpret_cast<void **>(factory.GetAddressOf())), "D2D1CreateFactory");
    check(factory->CreateDevice(dxgi.Get(), &d2d), "ID2D1Device");
    ComPtr<ID2D1DeviceContext1> context;
    check(d2d->CreateDeviceContext(D2D1_DEVICE_CONTEXT_OPTIONS_NONE, &context), "ID2D1DeviceContext");
    check(context.As(&resources), "ID2D1DeviceContext");
    check(DCompositionCreateDevice3(d2d.Get(), __uuidof(IDCompositionDesktopDevice), reinterpret_cast<void **>(composition.GetAddressOf())), "DCompositionCreateDevice3");
    check(composition->CreateTargetForHwnd(window, TRUE, &target), "CreateTargetForHwnd");
    check(DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory3), reinterpret_cast<IUnknown **>(write.GetAddressOf())), "DWriteCreateFactory");
    check(resources->CreateSolidColorBrush(D2D1::ColorF(0), &solid), "CreateSolidColorBrush");
    ComPtr<ID2D1Bitmap1> blank;
    const auto format = D2D1::BitmapProperties1(D2D1_BITMAP_OPTIONS_NONE, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_PREMULTIPLIED));
    check(resources->CreateBitmap(D2D1::SizeU(1, 1), nullptr, 0, format, &blank), "CreateBitmap");
    check(resources->CreateBitmapBrush(blank.Get(), D2D1::BitmapBrushProperties1(D2D1_EXTEND_MODE_CLAMP, D2D1_EXTEND_MODE_CLAMP, D2D1_INTERPOLATION_MODE_LINEAR), &image),
          "CreateBitmapBrush");
    root = layer();
    check(target->SetRoot(root.visual.Get()), "SetRoot");
}

ID2D1SolidColorBrush *Graphics::brush(Color color) {
    const unsigned long long key = static_cast<unsigned long long>(color.rgb) << 16 | unsigned(color.alpha * 1000);
    auto &found = brushes[key];
    if (!found) check(resources->CreateSolidColorBrush(color.value(), &found), "CreateSolidColorBrush");
    return found.Get();
}

Layer Graphics::layer() {
    Layer made;
    made.graphics = this;
    check(composition->CreateVisual(&made.visual), "CreateVisual");
    return made;
}

Surface Graphics::surface(int w, int h) {
    auto &free = pool[{ w, h }];
    if (!free.empty()) {
        Surface found = std::move(free.back());
        free.pop_back();
        pooled--;
        return found;
    }
    Surface made;
    made.width = w;
    made.height = h;
    check(composition->CreateSurface(UINT(w), UINT(h), DXGI_FORMAT_B8G8R8A8_UNORM, DXGI_ALPHA_MODE_PREMULTIPLIED, &made.surface), "CreateSurface");
    return made;
}

void Graphics::recycle(Surface &&surface) {
    if (!surface) return;
    if (pooled >= 32) pool.clear(), pooled = 0;
    auto &free = pool[{ surface.width, surface.height }];
    if (free.size() < 12) free.push_back(std::move(surface)), pooled++;
    surface = {};
}

void Graphics::draw(Surface &surface, const std::function<void(Painter &)> &body, const RECT *part) {
    ComPtr<ID2D1DeviceContext> context;
    POINT offset {};
    check(surface.surface->BeginDraw(part, __uuidof(ID2D1DeviceContext), reinterpret_cast<void **>(context.GetAddressOf()), &offset), "BeginDraw");
    const float left = part ? float(part->left) : 0, top = part ? float(part->top) : 0;
    const float right = part ? float(part->right) : float(surface.width), bottom = part ? float(part->bottom) : float(surface.height);
    context->SetDpi(96, 96);
    context->SetTransform(D2D1::Matrix3x2F::Translation(offset.x - left, offset.y - top));
    context->PushAxisAlignedClip(D2D1::RectF(left, top, right, bottom), D2D1_ANTIALIAS_MODE_ALIASED);
    context->Clear(D2D1::ColorF(0, 0));
    context->SetTextAntialiasMode(D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE);
    Painter painter(context.Get(), *this);
    body(painter);
    context->PopAxisAlignedClip();
    check(surface.surface->EndDraw(), "EndDraw");
    changed = true;
}

ID2D1PathGeometry *Graphics::rounded(float w, float h, Corners c) {
    auto &found = shapes[{ w, h, c.topLeft, c.topRight, c.bottomRight, c.bottomLeft }];
    if (found) return found.Get();
    if (shapes.size() > 512) {
        shapes.clear();
        return rounded(w, h, c);
    }
    check(factory->CreatePathGeometry(&found), "CreatePathGeometry");
    ComPtr<ID2D1GeometrySink> sink;
    check(found->Open(&sink), "Open");
    const auto arc = [&](float x, float y, float radius) {
        if (radius > 0) sink->AddArc(D2D1::ArcSegment({ x, y }, { radius, radius }, 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
    };
    sink->BeginFigure({ c.topLeft, 0 }, D2D1_FIGURE_BEGIN_FILLED);
    sink->AddLine({ w - c.topRight, 0 });
    arc(w, c.topRight, c.topRight);
    sink->AddLine({ w, h - c.bottomRight });
    arc(w - c.bottomRight, h, c.bottomRight);
    sink->AddLine({ c.bottomLeft, h });
    arc(0, h - c.bottomLeft, c.bottomLeft);
    sink->AddLine({ 0, c.topLeft });
    arc(c.topLeft, 0, c.topLeft);
    sink->EndFigure(D2D1_FIGURE_END_CLOSED);
    check(sink->Close(), "Close");
    return found.Get();
}

void Graphics::commit() {
    check(composition->Commit(), "Commit");
    changed = false;
}

void Graphics::settle() {
    check(composition->Commit(), "Commit");
    check(composition->WaitForCommitCompletion(), "WaitForCommitCompletion");
}

void Graphics::trim() {
    pool.clear();
    pooled = 0;
    shapes.clear();
    emoji.clear();
    d2d->ClearResources();
    ComPtr<IDXGIDevice3> dxgi;
    if (SUCCEEDED(d3d.As(&dxgi))) dxgi->Trim();
}
