#pragma once
#include <QFile>
#include <QJsonArray>
#include <QJsonObject>
#include <QSize>
#include <deque>
#include <vector>

struct Step {
    enum Kind { Set, Insert, Patch, Wheel } kind;
    QString slot;
    QJsonValue value;
    int at = 0;
    double dx = 0, dy = 0, x = 0, y = 0;
    int phase = 0;
};

class Script {
public:
    explicit Script(const QString &path);

    QString name;
    QSize size;
    int frames = 0;
    QJsonObject takeState() { return std::exchange(state, {}); }
    std::vector<Step> next();
    void readAhead();

private:
    QFile file;
    QJsonObject state;
    std::deque<std::vector<Step>> ahead;
};
