#include "Scene.h"

void drawAvatar(Painter &painter, float x, float y, float size, const std::wstring &name, int hue, bool online) {
    const float radius = size / 2;
    const D2D1_GRADIENT_STOP stops[] = { { 0, hsl(float(hue), 0.7f, 0.62f).value() }, { 1, hsl(float((hue + 24) % 360), 0.72f, 0.48f).value() } };
    ComPtr<ID2D1GradientStopCollection> collection;
    check(painter.context->CreateGradientStopCollection(stops, 2, &collection), "CreateGradientStopCollection");
    ComPtr<ID2D1LinearGradientBrush> gradient;
    check(painter.context->CreateLinearGradientBrush(D2D1::LinearGradientBrushProperties({ x, y }, { x, y + size }), collection.Get(), &gradient), "CreateLinearGradientBrush");
    painter.context->FillEllipse(D2D1::Ellipse({ x + radius, y + radius }, radius, radius), gradient.Get());
    auto letter = Text::make(painter.graphics, name.substr(0, 1), { .size = std::round(size * 0.42f), .weight = 600 });
    letter.draw(painter, std::round(x + (size - letter.width) / 2), std::round(y + (size - letter.height) / 2), theme::white);
    if (!online) return;
    painter.circle(x + size - 7, y + size - 7, 7, theme::background);
    painter.circle(x + size - 7, y + size - 7, 5, theme::green);
}
