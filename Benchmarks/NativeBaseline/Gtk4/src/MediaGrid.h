#pragma once
#include "Scene.h"
#include <map>

class MediaGrid : public Scene {
public:
    explicit MediaGrid(const Setting &setting);
    void apply(const Step &step) override;
    void scroll(double distance) override;
    bool advance(double now) override;
    void pictureArrived() override { hasNewPictures = isStale = true; }
    NodeHandle draw() override;

private:
    struct Row {
        double y;
        int title, first, count;
    };

    struct Line {
        int row = -1;
        NodeHandle node;
        bool isComplete = false;
    };

    static constexpr int columns = 10, sectionHeight = 33;
    static constexpr double spacing = 2, barMargin = 12, barHeight = 48;

    void populate();
    void build(Line &line);
    NodeHandle section(int title) const;
    float seenY(const Row &row) const;
    NodeHandle grid();
    void drawBar(Nodes &nodes, GskRenderNode *grid);

    std::vector<Tile> tiles;
    Pictures &pictures;
    PangoContext *text;
    const double width, height, cell;
    std::vector<Row> rows;
    std::vector<int> titles;
    double contentHeight = 0, top = 0, now = 0;
    bool isStale = true, hasNewPictures = false;
    std::vector<int> picked;
    std::vector<Line> live;
    Line pinned;
    std::map<std::string, Badge> badges;
    NodeHandle check, share;
    float shareWidth = 0;
    CrossfadeText selected;
    ScrollBar scrollBar;
};
