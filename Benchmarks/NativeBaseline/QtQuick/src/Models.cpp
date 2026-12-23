#include "Models.h"
#include <QJsonArray>

int photoNumber(const QString &name) { return QStringView(name).sliced(name.indexOf(u':') + 1).toInt(); }

GridModel::GridModel(int columns, std::vector<Tile> source, QObject *parent) : QAbstractListModel(parent), tiles(std::move(source))
{
    int title = -1;
    rowOfTile.resize(tiles.size());
    numbers.resize(tiles.size());
    for (int i = 0; i < int(tiles.size()); i++) {
        numbers[i] = tiles[i].photo.isEmpty() ? 0 : photoNumber(tiles[i].photo);
        if (tiles[i].header) {
            title = i;
            continue;
        }
        if (rows.empty() || rows.back().title != title || rows.back().count == columns) rows.push_back({ title, i, 0, 0 });
        rows.back().count++;
        rowOfTile[i] = int(rows.size()) - 1;
        tileOfIdentifier[tiles[i].id] = i;
    }
}

QVariant GridModel::data(const QModelIndex &index, int role) const
{
    const auto &row = rows[index.row()];
    switch (role) {
    case Section: return row.title < 0 ? QString() : tiles[row.title].title;
    case First: return row.first;
    case Count: return row.count;
    case Picked: return row.picked;
    default: return {};
    }
}

QHash<int, QByteArray> GridModel::roleNames() const { return { { Section, "section" }, { First, "first" }, { Count, "count" }, { Picked, "picked" } }; }

void GridModel::pick(const QList<int> &ids)
{
    const QSet<int> next(ids.begin(), ids.end());
    QSet<int> changed;
    const auto toggle = [&](int id) {
        const auto found = tileOfIdentifier.constFind(id);
        if (found == tileOfIdentifier.constEnd()) return;
        const int row = rowOfTile[*found];
        rows[row].picked ^= 1 << (*found - rows[row].first);
        changed.insert(row);
    };
    for (int id : next)
        if (!chosen.contains(id)) toggle(id);
    for (int id : chosen)
        if (!next.contains(id)) toggle(id);
    chosen = next;
    for (int row : changed) emit dataChanged(index(row), index(row), { Picked });
}

QHash<int, QByteArray> ChatModel::roleNames() const
{
    return { { Kind, "kind" }, { Out, "out" }, { Head, "head" }, { Tail, "tail" }, { Sender, "sender" }, { Hue, "hue" }, { Text, "body" }, { QuoteSender, "quoteSender" }, { QuoteText, "quoteText" },
             { LinkSite, "linkSite" }, { LinkTitle, "linkTitle" }, { LinkText, "linkText" }, { LinkPhoto, "linkPhoto" }, { Photos, "photos" }, { PhotoHeight, "photoHeight" }, { File, "file" },
             { Size, "size" }, { Progress, "progress" }, { Peaks, "peaks" }, { Duration, "duration" }, { Reactions, "reactions" }, { Edited, "edited" }, { Time, "time" }, { Day, "day" } };
}

QVariant ChatModel::data(const QModelIndex &index, int role) const
{
    const auto &m = messages[index.row()];
    switch (role) {
    case Kind: return m.hasLink ? QStringLiteral("link") : m.kind;
    case Out: return m.out;
    case Head: return m.head;
    case Tail: return m.tail;
    case Sender: return m.sender;
    case Hue: return m.hue;
    case Text: return QVariant::fromValue(Formatted::markdown(m.text));
    case QuoteSender: return m.hasQuote ? m.quoteSender : QString();
    case QuoteText: return m.quoteText;
    case LinkSite: return m.linkSite;
    case LinkTitle: return m.linkTitle;
    case LinkText: return m.linkText;
    case LinkPhoto: return m.hasLink ? photoNumber(m.linkPhoto) : 0;
    case Photos: return QVariant::fromValue(QList<int> { photoNumber(m.photos[0]), photoNumber(m.photos[1]), photoNumber(m.photos[2]), photoNumber(m.photos[3]) });
    case PhotoHeight: return m.height;
    case File: return m.file;
    case Size: return m.size;
    case Progress: return m.progress;
    case Peaks: return QVariant::fromValue(m.peaks);
    case Duration: return m.duration;
    case Reactions: {
        QVariantList made;
        for (const auto &reaction : m.reactions) made.append(QVariantMap { { "emoji", reaction.emoji }, { "count", reaction.count }, { "mine", reaction.mine } });
        return made;
    }
    case Edited: return m.edited;
    case Time: return m.time;
    case Day: return m.day;
    default: return {};
    }
}

void ChatModel::load(const QJsonArray &items)
{
    beginResetModel();
    messages.clear();
    messages.reserve(items.size());
    for (const auto &item : items) messages.emplace_back(item.toObject());
    endResetModel();
}

void ChatModel::insert(int at, const QJsonObject &fields)
{
    beginInsertRows({}, at, at);
    messages.emplace(messages.begin() + at, fields);
    endInsertRows();
}

void ChatModel::patch(int at, const QJsonObject &fields)
{
    messages[at].reactions = Message::readReactions(fields["reactions"].toArray());
    emit dataChanged(index(at), index(at), { Reactions });
}
