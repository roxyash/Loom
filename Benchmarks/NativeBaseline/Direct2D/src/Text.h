#pragma once
#include "Graphics.h"

struct Style {
    float size = 14;
    int weight = 400;
    float maxWidth = 100000;
    int lines = 1;
    const wchar_t *family = L"Segoe UI";
};

struct Text {
    ComPtr<IDWriteTextLayout> layout;
    float width = 0, height = 0, lineHeight = 0;
    bool colored = false;

    static Text make(Graphics &graphics, const std::wstring &text, const Style &style);
    void draw(Painter &painter, float x, float y, Color color) const;
    std::vector<D2D1_RECT_F> rects(int start, int length) const;
};

Text middleElided(Graphics &graphics, const std::wstring &text, const Style &style);
