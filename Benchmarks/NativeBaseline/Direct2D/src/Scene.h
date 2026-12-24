#pragma once
#include "List.h"
#include "Pictures.h"
#include "Script.h"
#include "Text.h"
#include <memory>

struct Context {
    Graphics &graphics;
    Pictures &pictures;
    float width, height;
};

class Scene {
public:
    virtual ~Scene() = default;
    virtual void apply(const Step &step, double time) = 0;
    virtual void arrived(const std::vector<unsigned long long> &) {}
    virtual void update(double time) = 0;
    virtual bool animating(double) const { return true; }
};

std::unique_ptr<Scene> makeMediaGrid(Context context, const Script &script);
std::unique_ptr<Scene> makeMediaZoom(Context context, const Script &script);
std::unique_ptr<Scene> makeStickerGrid(Context context, const Script &script);
std::unique_ptr<Scene> makeSearch(Context context, const Script &script);
std::unique_ptr<Scene> makeChat(Context context, const Script &script);

struct Sprite {
    Layer layer;
    int sheet = -1, frame = -1;
    float size = 0, scale = 0;

    void place(Pictures &pictures, int nextSheet, int nextFrame, float nextSize, float nextScale) {
        if (nextSheet != sheet) {
            sheet = nextSheet;
            layer.content(pictures.sheet(sheet));
            frame = -1;
        }
        if (nextFrame == frame && nextSize == size && nextScale == scale) return;
        frame = nextFrame;
        size = nextSize;
        scale = nextScale;
        const float side = Pictures::side, x = float(frame % Pictures::columns) * side, y = float(frame / Pictures::columns) * side;
        const float factor = size / side * scale, grow = size * (scale - 1) / 2;
        layer.clip(D2D1::RectF(x, y, x + side, y + side));
        layer.transform(D2D1::Matrix3x2F::Translation(-x, -y) * D2D1::Matrix3x2F::Scale(factor, factor) * D2D1::Matrix3x2F::Translation(-grow, -grow));
    }
};

void drawAvatar(Painter &painter, float x, float y, float size, const std::wstring &name, int hue, bool online);
