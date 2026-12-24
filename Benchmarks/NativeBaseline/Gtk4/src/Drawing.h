#pragma once
#include "Handles.h"
#include <string>
#include <vector>

namespace Theme {
constexpr GdkRGBA text { 0, 0, 0, 1 }, secondary { 0x8e / 255.f, 0x8e / 255.f, 0x93 / 255.f, 1 }, accent { 0x24 / 255.f, 0x81 / 255.f, 0xcc / 255.f, 1 }, background { 0xef / 255.f, 0xef / 255.f, 0xf3 / 255.f, 1 },
    surface { 0xf4 / 255.f, 0xf4 / 255.f, 0xf5 / 255.f, 1 }, green { 0x34 / 255.f, 0xc7 / 255.f, 0x59 / 255.f, 1 },
    white { 1, 1, 1, 1 }, icon { 0xe5 / 255.f, 0xe5 / 255.f, 0xea / 255.f, 0.6f }, shade { 0, 0, 0, 0.5f };
constexpr const char *backgroundName = "#efeff3";
}

class Nodes {
public:
    void add(GskRenderNode *node) { nodes.push_back(node); }
    bool isEmpty() const { return nodes.empty(); }
    NodeHandle join();
    ~Nodes();

private:
    std::vector<GskRenderNode *> nodes;
};

GdkRGBA hsl(double hue, double saturation, double lightness);
GdkRGBA faded(GdkRGBA color, double opacity);
GskRenderNode *roundedColor(const graphene_rect_t &bounds, float radius, const GdkRGBA &color);
GskRenderNode *moved(GskRenderNode *node, float x, float y);
GskRenderNode *textNode(PangoLayout *layout, const GdkRGBA &color, float x, float y);
LayoutHandle textLayout(PangoContext *context, const std::string &text, double size, PangoWeight weight);

void addAvatar(Nodes &nodes, PangoContext *context, const std::string &name, int hue, float x, float y, float side);

struct Badge {
    TextureHandle texture;
    int width = 0, height = 0;

    Badge(PangoContext *context, const std::string &duration);
    graphene_rect_t placed(float right, float lower) const { return GRAPHENE_RECT_INIT(right - float(width), lower - float(height), float(width), float(height)); }
};

class CrossfadeText {
public:
    CrossfadeText(PangoContext *context, double size, PangoWeight weight) : context(context), size(size), weight(weight) {}
    void set(const std::string &text, double now);
    bool isMoving(double now) const { return now < changedAt + length; }
    void draw(Nodes &nodes, double now, float x, float centerY) const;

private:
    static constexpr double length = 0.22;
    PangoContext *context;
    const double size;
    const PangoWeight weight;
    std::string text;
    LayoutHandle shown, leaving;
    double changedAt = -1;
};

class ScrollBar {
public:
    void show(double now) { shownAt = now; }
    bool isMoving(double now) const { return now < shownAt + rest + fade; }
    bool isFading(double now) const { return now >= shownAt + rest && isMoving(now); }
    GskRenderNode *draw(double now, double top, double width, double height, double contentHeight) const;

private:
    static constexpr double rest = 0.9, fade = 0.3;
    double shownAt = -10;
};
