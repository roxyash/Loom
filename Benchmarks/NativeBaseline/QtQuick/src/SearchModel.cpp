#include "SearchModel.h"
#include <algorithm>

SearchModel::SearchModel(std::shared_ptr<const SearchData> data, QObject *parent) : QAbstractListModel(parent), source(std::move(data)) { filter({}); }

QHash<int, QByteArray> SearchModel::roleNames() const
{
    return { { Section, "section" }, { IsChat, "isChat" }, { Hue, "hue" }, { Name, "name" }, { Title, "title" }, { Text, "body" }, { Time, "time" } };
}

QVariant SearchModel::data(const QModelIndex &index, int role) const
{
    const int row = index.row();
    if (row < int(chats.size())) {
        const auto &chat = source->chats[chats[row]];
        switch (role) {
        case Section: return QStringLiteral("CHATS");
        case IsChat: return true;
        case Hue: return chat.hue;
        case Name: return chat.title;
        case Title: return QVariant::fromValue(Formatted::matching(chat.title, chat.lowerTitle, query));
        case Text: return QVariant::fromValue(Formatted::matching(chat.text, chat.lowerText, query));
        case Time: return QString();
        default: return {};
        }
    }
    const auto &message = source->messages[messages[row - int(chats.size())]];
    switch (role) {
    case Section: return QStringLiteral("MESSAGES");
    case IsChat: return false;
    case Hue: return message.hue;
    case Name: return message.sender;
    case Title: return QVariant::fromValue(Formatted { message.sender, {} });
    case Text: return QVariant::fromValue(Formatted::matching(message.text, message.lowerText, query));
    case Time: return message.time;
    default: return {};
    }
}

void SearchModel::filter(const QString &text)
{
    query = text.trimmed().toLower();
    std::vector<int> nextChats, nextMessages;
    for (int i = 0; i < int(source->chats.size()); i++)
        if (query.isEmpty() || source->chats[i].lowerTitle.contains(query) || source->chats[i].lowerText.contains(query)) nextChats.push_back(i);
    for (int i = 0; i < int(source->messages.size()); i++)
        if (query.isEmpty() || source->messages[i].lowerText.contains(query)) nextMessages.push_back(i);
    const int before = rowCount(), count = int(nextChats.size() + nextMessages.size());
    const auto swap = [&] {
        chats = std::move(nextChats);
        messages = std::move(nextMessages);
    };
    if (count < before) {
        beginRemoveRows({}, count, before - 1);
        swap();
        endRemoveRows();
    } else if (count > before) {
        beginInsertRows({}, before, count - 1);
        swap();
        endInsertRows();
    } else {
        swap();
    }
    const int kept = qMin(before, count);
    if (kept > 0) emit dataChanged(index(0), index(kept - 1));
}

QVariant PeopleModel::data(const QModelIndex &index, int role) const
{
    const auto &chat = source->chats[shown[index.row()]];
    switch (role) {
    case Name: return chat.title;
    case Hue: return chat.hue;
    case Online: return chat.online;
    default: return {};
    }
}

void PeopleModel::show(const std::vector<int> &chats)
{
    const std::vector<int> next(chats.begin(), chats.begin() + qMin<size_t>(24, chats.size()));
    for (int row = int(shown.size()) - 1; row >= 0; row--) {
        if (std::binary_search(next.begin(), next.end(), shown[row])) continue;
        const int last = row;
        while (row > 0 && !std::binary_search(next.begin(), next.end(), shown[row - 1])) row--;
        beginRemoveRows({}, row, last);
        shown.erase(shown.begin() + row, shown.begin() + last + 1);
        endRemoveRows();
    }
    for (int row = 0; row < int(next.size()); row++) {
        if (row < int(shown.size()) && shown[row] == next[row]) continue;
        int last = row;
        while (last + 1 < int(next.size()) && (row >= int(shown.size()) || next[last + 1] < shown[row])) last++;
        beginInsertRows({}, row, last);
        shown.insert(shown.begin() + row, next.begin() + row, next.begin() + last + 1);
        endInsertRows();
        row = last;
    }
}
