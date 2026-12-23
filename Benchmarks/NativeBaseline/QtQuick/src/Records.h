#pragma once
#include <QJsonObject>
#include <QObject>
#include <QString>
#include <QVector>
#include <array>

struct Tile {
    int id = 0;
    bool header = false, video = false;
    QString title, photo, duration;
    int hue = 0;

    explicit Tile(const QJsonObject &fields);
};

struct Chat {
    int id = 0, hue = 0;
    bool online = false;
    QString title, text, lowerTitle, lowerText;

    explicit Chat(const QJsonObject &fields);
};

struct Reaction {
    QString emoji;
    int count = 0;
    bool mine = false;
};

struct Message {
    int id = 0, hue = 0, height = 0, size = 0;
    bool out = false, head = false, tail = false, edited = false, hasQuote = false, hasLink = false;
    double progress = 0;
    QString kind, sender, text, lowerText, time, day, file, duration, quoteSender, quoteText, linkSite, linkTitle, linkText, linkPhoto;
    std::array<QString, 4> photos;
    QVector<float> peaks;
    QVector<Reaction> reactions;

    Message() = default;
    explicit Message(const QJsonObject &fields);
    static QVector<Reaction> readReactions(const QJsonArray &items);
};
