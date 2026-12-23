#pragma once
#include "FormattedText.h"
#include "Records.h"
#include <QAbstractListModel>
#include <QSet>
#include <QtQml/qqmlregistration.h>
#include <vector>

class GridModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Role { Header = Qt::UserRole + 1, Section, First, Count, Picked };

    GridModel(int columns, std::vector<Tile> tiles, QObject *parent);
    int rowCount(const QModelIndex &parent = {}) const override { return parent.isValid() ? 0 : int(rows.size()); }
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    int tileCount() const { return int(tiles.size()); }
    void pick(const QList<int> &ids);

    Q_INVOKABLE int photo(int tile) const { return numbers[tile]; }
    Q_INVOKABLE QColor fallback(int tile) const { return QColor::fromHslF(tiles[tile].hue / 360.0f, 0.34f, 0.76f); }
    Q_INVOKABLE bool video(int tile) const { return tiles[tile].video; }
    Q_INVOKABLE QString duration(int tile) const { return tiles[tile].duration; }
    Q_INVOKABLE int identifier(int tile) const { return tiles[tile].id; }
    Q_INVOKABLE int hue(int tile) const { return tiles[tile].hue; }

private:
    struct Row {
        int title, first, count, picked;
    };
    std::vector<Tile> tiles;
    std::vector<int> numbers;
    std::vector<Row> rows;
    std::vector<int> rowOfTile;
    QHash<int, int> tileOfIdentifier;
    QSet<int> chosen;
};

class ChatModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Role { Kind = Qt::UserRole + 1, Out, Head, Tail, Sender, Hue, Text, QuoteSender, QuoteText, LinkSite, LinkTitle, LinkText, LinkPhoto, Photos, PhotoHeight, File, Size, Progress,
                Peaks, Duration, Reactions, Edited, Time, Day };

    explicit ChatModel(QObject *parent) : QAbstractListModel(parent) {}
    int rowCount(const QModelIndex &parent = {}) const override { return parent.isValid() ? 0 : int(messages.size()); }
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    void load(const QJsonArray &items);
    void insert(int at, const QJsonObject &fields);
    void patch(int at, const QJsonObject &fields);

private:
    std::vector<Message> messages;
};

int photoNumber(const QString &name);
