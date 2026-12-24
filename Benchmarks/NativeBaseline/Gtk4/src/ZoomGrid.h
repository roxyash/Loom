#pragma once
#include "Scene.h"
#include <map>

class ZoomGrid : public Scene {
public:
    explicit ZoomGrid(const Setting &setting);
    void apply(const Step &step) override;
    void scroll(double distance) override;
    bool advance(double now) override;
    void pictureArrived() override { isStale = true; }
    NodeHandle draw() override;

private:
    struct Square {
        double x = 0, y = 0, side = 0;
    };

    struct Placed {
        int index = -1;
        Square from, to;
        SharedTexture photo;
        int photoSide = 0;
        const Badge *badge = nullptr;
    };

    double cell(int count) const { return (width - spacing * (count - 1)) / count; }
    double contentHeight() const;
    Square place(int index, int count) const;
    Square place(int index) const { return place(index, columns); }
    Square start(int index) const;
    Square shown(const Placed &tile) const;
    void setColumns(int count);
    void moveTo(double value);
    bool isSeen(const Square &square) const;
    void load();
    void populate();
    const Badge *badge(const std::string &duration);
    GskRenderNode *draw(Placed &tile, float radius, bool isStaying);

    static constexpr double spacing = 2, builtAhead = 0.5, keptAhead = 2.5;

    std::vector<Tile> tiles;
    Pictures &pictures;
    PangoContext *text;
    const double width, height;
    int columns = 4, columnsFrom = 4, loadedFrom = 0, loadedTo = 0, flyingFrom = 0, flyingTo = 0;
    double top = 0, shift = 0, now = 0, began = 0, share = 1, radiusFrom = 8, radiusTo = 8;
    bool isStale = true;
    std::vector<Placed> live, leaving;
    std::map<std::string, Badge> badges;
    ScrollBar scrollBar;
};
