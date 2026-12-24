#pragma once
#include "MarkedText.h"
#include "Scene.h"
#include <map>

class SearchList : public Scene {
public:
    explicit SearchList(const Setting &setting);
    void apply(const Step &step) override;
    void scroll(double distance) override;
    bool advance(double now) override;
    void pictureArrived() override {}
    NodeHandle draw() override;

private:
    struct Entry {
        bool isChat = false, isOnline = false;
        int hue = 0;
        std::string name, body, time, lowerName, lowerBody;
    };

    struct Shaped {
        LayoutHandle name, time, body;
        float nameY = 0, bodyY = 0, height = 0;
        int markedFor = -1;
        NodeHandle avatar, node;
    };

    struct Person {
        int entry = 0;
        double from = 0, to = 0, movedAt = 0, appearedAt = 0, leftAt = 0;
        bool isLeaving = false;
        NodeHandle node;
    };

    struct Row {
        enum class Kind { Header, Entry } kind;
        int index;
    };

    int rowCount() const;
    Row rowAt(int row) const;
    float heightOf(int row);
    double estimatedY(int row) const;
    void setQuery(const std::string &text);
    void settle();
    Shaped &shaped(int entry);
    void mark(int entry, Shaped &line);
    void showPeople();
    double personX(const Person &person) const;
    void drawField();
    void drawPerson(Nodes &nodes, Person &person);
    NodeHandle drawPeople();
    NodeHandle drawResults();
    NodeHandle header(const char *title) const;

    static constexpr float chatHeight = 54, headerHeight = 27, resultsTop = 132, textLeft = 64;
    static constexpr double messageHeight = 60, slide = 0.2;

    PangoContext *text;
    const float width, height;
    std::vector<Entry> entries;
    std::vector<int> found;
    int foundChats = 0, queryNumber = 0;
    std::string query;
    std::map<int, Shaped> lines;
    std::vector<Person> people;
    NodeHandle chatsHeader, messagesHeader, field, results;
    int firstRow = 0;
    double firstOffset = 0, now = 0;
    double changedAt = -1;
    bool isStale = true;
    ScrollBar scrollBar;
};
