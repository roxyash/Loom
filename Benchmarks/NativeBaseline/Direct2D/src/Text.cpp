#include "Text.h"

namespace {

float lineHeight(Graphics &graphics, float size) {
    static float ratio = 0;
    if (ratio == 0) {
        ComPtr<IDWriteFontCollection> fonts;
        ComPtr<IDWriteFactory> base;
        check(graphics.write.As(&base), "IDWriteFactory");
        check(base->GetSystemFontCollection(&fonts), "GetSystemFontCollection");
        UINT32 index = 0;
        BOOL exists = FALSE;
        fonts->FindFamilyName(L"Segoe UI", &index, &exists);
        check(exists ? S_OK : E_FAIL, "Segoe UI");
        ComPtr<IDWriteFontFamily> family;
        ComPtr<IDWriteFont> font;
        check(fonts->GetFontFamily(index, &family), "GetFontFamily");
        check(family->GetFirstMatchingFont(DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STRETCH_NORMAL, DWRITE_FONT_STYLE_NORMAL, &font), "GetFirstMatchingFont");
        DWRITE_FONT_METRICS metrics;
        font->GetMetrics(&metrics);
        ratio = float(metrics.ascent + metrics.descent) / metrics.designUnitsPerEm;
    }
    return std::floor(ratio * size);
}

bool hasEmoji(const std::wstring &text) {
    for (const wchar_t unit : text)
        if (unit >= 0xd83c && unit <= 0xd83e) return true;
    return false;
}

const Emoji &emojiPicture(Graphics &graphics, const std::wstring &cluster, float size) {
    Emoji &made = graphics.emoji[{ cluster, size }];
    if (made.bitmap) return made;
    ComPtr<IDWriteTextFormat> format;
    check(graphics.write->CreateTextFormat(L"Segoe UI Emoji", nullptr, DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, size, L"en-us", &format), "CreateTextFormat");
    ComPtr<IDWriteTextLayout> layout;
    check(graphics.write->CreateTextLayout(cluster.c_str(), UINT32(cluster.size()), format.Get(), 1000, 1000, &layout), "CreateTextLayout");
    DWRITE_TEXT_METRICS metrics {};
    layout->GetMetrics(&metrics);
    DWRITE_LINE_METRICS line {};
    UINT32 lines = 0;
    check(layout->GetLineMetrics(&line, 1, &lines), "GetLineMetrics");
    made.baseline = line.baseline;
    const auto properties = D2D1::BitmapProperties1(D2D1_BITMAP_OPTIONS_TARGET, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_PREMULTIPLIED));
    const auto pixels = D2D1::SizeU(UINT32(std::ceil(metrics.widthIncludingTrailingWhitespace)) + 2, UINT32(std::ceil(metrics.height)) + 2);
    ID2D1DeviceContext *context = graphics.resources.Get();
    check(context->CreateBitmap(pixels, nullptr, 0, properties, &made.bitmap), "CreateBitmap");
    context->SetTarget(made.bitmap.Get());
    context->BeginDraw();
    context->Clear(D2D1::ColorF(0, 0));
    context->DrawTextLayout({ 1, 1 }, layout.Get(), graphics.brush({ 0 }), D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT);
    check(context->EndDraw(), "EndDraw");
    context->SetTarget(nullptr);
    return made;
}

class Renderer : public IDWriteTextRenderer {
public:
    Renderer(Painter &painter, ID2D1Brush *ink) : painter(painter), ink(ink) {}

    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID id, void **found) override {
        const bool known = id == __uuidof(IUnknown) || id == __uuidof(IDWritePixelSnapping) || id == __uuidof(IDWriteTextRenderer);
        *found = known ? this : nullptr;
        return known ? S_OK : E_NOINTERFACE;
    }
    ULONG STDMETHODCALLTYPE AddRef() override { return 1; }
    ULONG STDMETHODCALLTYPE Release() override { return 1; }
    HRESULT STDMETHODCALLTYPE IsPixelSnappingDisabled(void *, BOOL *disabled) override {
        *disabled = FALSE;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GetCurrentTransform(void *, DWRITE_MATRIX *matrix) override {
        painter.context->GetTransform(reinterpret_cast<D2D1_MATRIX_3X2_F *>(matrix));
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GetPixelsPerDip(void *, FLOAT *pixels) override {
        *pixels = 1;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE DrawGlyphRun(void *, FLOAT x, FLOAT y, DWRITE_MEASURING_MODE mode, const DWRITE_GLYPH_RUN *run, const DWRITE_GLYPH_RUN_DESCRIPTION *description, IUnknown *effect) override {
        ComPtr<IDWriteFontFace2> face;
        if (SUCCEEDED(run->fontFace->QueryInterface(IID_PPV_ARGS(&face))) && face->IsColorFont()) {
            const Emoji &picture = emojiPicture(painter.graphics, { description->string, description->stringLength }, run->fontEmSize);
            const auto size = picture.bitmap->GetSize();
            float start = x;
            if (run->bidiLevel % 2 && run->glyphAdvances)
                for (UINT32 glyph = 0; glyph < run->glyphCount; glyph++) start -= run->glyphAdvances[glyph];
            const float left = std::round(start) - 1, top = std::round(y - picture.baseline) - 1;
            const float opacity = static_cast<ID2D1SolidColorBrush *>(brushOf(effect))->GetColor().a;
            painter.context->DrawBitmap(picture.bitmap.Get(), D2D1::RectF(left, top, left + size.width, top + size.height), opacity);
        } else {
            painter.context->DrawGlyphRun({ x, y }, run, brushOf(effect), mode);
        }
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE DrawUnderline(void *, FLOAT x, FLOAT y, const DWRITE_UNDERLINE *line, IUnknown *effect) override {
        painter.context->FillRectangle(D2D1::RectF(x, y + line->offset, x + line->width, y + line->offset + line->thickness), brushOf(effect));
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE DrawStrikethrough(void *, FLOAT x, FLOAT y, const DWRITE_STRIKETHROUGH *line, IUnknown *effect) override {
        painter.context->FillRectangle(D2D1::RectF(x, y + line->offset, x + line->width, y + line->offset + line->thickness), brushOf(effect));
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE DrawInlineObject(void *context, FLOAT x, FLOAT y, IDWriteInlineObject *object, BOOL sideways, BOOL reversed, IUnknown *effect) override {
        return object->Draw(context, this, x, y, sideways, reversed, effect);
    }

private:
    ID2D1Brush *brushOf(IUnknown *effect) const { return effect ? static_cast<ID2D1Brush *>(effect) : ink; }

    Painter &painter;
    ID2D1Brush *ink;
};

}

Text Text::make(Graphics &graphics, const std::wstring &text, const Style &style) {
    static std::map<std::pair<std::pair<float, int>, std::wstring>, ComPtr<IDWriteTextFormat>> formats;
    auto &format = formats[{ { style.size, style.weight }, style.family }];
    if (!format) {
        check(graphics.write->CreateTextFormat(style.family, nullptr, DWRITE_FONT_WEIGHT(style.weight), DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, style.size, L"en-us", &format),
              "CreateTextFormat");
    }
    Text made;
    made.colored = hasEmoji(text);
    made.lineHeight = ::lineHeight(graphics, style.size);
    const float spacing = std::floor(made.lineHeight * 0.12f), pitch = made.lineHeight + spacing;
    const float tall = style.lines > 0 ? pitch * style.lines + 0.5f : 100000;
    check(graphics.write->CreateTextLayout(text.c_str(), UINT32(text.size()), format.Get(), style.maxWidth, tall, &made.layout), "CreateTextLayout");
    made.layout->SetWordWrapping(style.lines == 1 ? DWRITE_WORD_WRAPPING_NO_WRAP : DWRITE_WORD_WRAPPING_WRAP);
    made.layout->SetLineSpacing(DWRITE_LINE_SPACING_METHOD_UNIFORM, pitch, made.lineHeight - 2 * spacing);
    if (style.lines > 0 && style.maxWidth < 100000) {
        ComPtr<IDWriteInlineObject> ellipsis;
        check(graphics.write->CreateEllipsisTrimmingSign(format.Get(), &ellipsis), "CreateEllipsisTrimmingSign");
        const DWRITE_TRIMMING trimming { DWRITE_TRIMMING_GRANULARITY_CHARACTER, 0, 0 };
        made.layout->SetTrimming(&trimming, ellipsis.Get());
    }
    DWRITE_TEXT_METRICS metrics {};
    made.layout->GetMetrics(&metrics);
    const int lines = style.lines > 0 ? std::min(int(metrics.lineCount), style.lines) : int(metrics.lineCount);
    made.width = std::ceil(std::min(metrics.widthIncludingTrailingWhitespace, style.maxWidth));
    made.height = text.empty() ? 0 : lines * made.lineHeight + (lines - 1) * spacing;
    return made;
}

void Text::draw(Painter &painter, float x, float y, Color color) const {
    if (!colored) {
        painter.context->DrawTextLayout({ x, y }, layout.Get(), painter.brush(color), D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT);
        return;
    }
    Renderer renderer(painter, painter.brush(color));
    check(layout->Draw(nullptr, &renderer, x, y), "Draw");
}

std::vector<D2D1_RECT_F> Text::rects(int start, int length) const {
    std::vector<D2D1_RECT_F> made;
    if (length <= 0) return made;
    UINT32 count = 0;
    layout->HitTestTextRange(UINT32(start), UINT32(length), 0, 0, nullptr, 0, &count);
    std::vector<DWRITE_HIT_TEST_METRICS> found(count);
    if (!count || FAILED(layout->HitTestTextRange(UINT32(start), UINT32(length), 0, 0, found.data(), count, &count))) return made;
    for (const auto &area : found) {
        if (area.top + lineHeight > height + lineHeight / 2) continue;
        made.push_back(D2D1::RectF(area.left, area.top, area.left + area.width, area.top + lineHeight));
    }
    return made;
}

Text middleElided(Graphics &graphics, const std::wstring &text, const Style &style) {
    Style free = style;
    free.maxWidth = 100000;
    Text whole = Text::make(graphics, text, free);
    if (whole.width <= style.maxWidth) return whole;
    for (size_t keep = text.size() - 1; keep > 1; keep--) {
        Text cut = Text::make(graphics, text.substr(0, (keep + 1) / 2) + L"…" + text.substr(text.size() - keep / 2), free);
        if (cut.width <= style.maxWidth) return cut;
    }
    return whole;
}
