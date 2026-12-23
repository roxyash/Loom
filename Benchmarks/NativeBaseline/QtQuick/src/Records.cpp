#include "Records.h"
#include <QJsonArray>

Tile::Tile(const QJsonObject &fields)
    : id(fields["id"].toInt()), header(fields["header"].toBool()), video(fields["video"].toBool()), title(fields["title"].toString()),
      photo(fields["photo"].toString()), duration(fields["duration"].toString()), hue(fields["hue"].toInt())
{
}

Chat::Chat(const QJsonObject &fields)
    : id(fields["id"].toInt()), hue(fields["hue"].toInt()), online(fields["online"].toBool()), title(fields["title"].toString()), text(fields["text"].toString()),
      lowerTitle(title.toLower()), lowerText(text.toLower())
{
}

QVector<Reaction> Message::readReactions(const QJsonArray &items)
{
    QVector<Reaction> made;
    made.reserve(items.size());
    for (const auto &item : items) {
        const auto fields = item.toObject();
        made.append({ fields["emoji"].toString(), fields["count"].toInt(), fields["mine"].toBool() });
    }
    return made;
}

Message::Message(const QJsonObject &fields)
    : id(fields["id"].toInt()), hue(fields["hue"].toInt()), height(fields["height"].toInt()), size(fields["size"].toInt()), out(fields["out"].toBool()),
      head(fields["head"].toBool()), tail(fields["tail"].toBool()), edited(fields["edited"].toBool()), progress(fields["progress"].toDouble()),
      kind(fields["kind"].toString()), sender(fields["sender"].toString()), text(fields["text"].toString()), time(fields["time"].toString()),
      day(fields["day"].toString()), file(fields["file"].toString()), duration(fields["duration"].toString()),
      reactions(readReactions(fields["reactions"].toArray()))
{
    lowerText = text.toLower();
    const auto quote = fields["quote"].toObject(), link = fields["link"].toObject();
    hasQuote = !quote.isEmpty();
    quoteSender = quote["sender"].toString();
    quoteText = quote["text"].toString();
    hasLink = !link.isEmpty();
    linkSite = link["site"].toString();
    linkTitle = link["title"].toString();
    linkText = link["text"].toString();
    linkPhoto = link["photo"].toString();
    const auto names = fields["photos"].toArray();
    for (int i = 0; i < 4 && i < names.size(); i++) photos[i] = names[i].toString();
    for (const auto &peak : fields["peaks"].toArray()) peaks.append(float(peak.toDouble()));
}
