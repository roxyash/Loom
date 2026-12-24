#pragma once
#include "FormattedText.h"
#include "Records.h"
#include <QAbstractListModel>
#include <memory>
#include <vector>

struct SearchData {
    std::vector<Chat> chats;
    std::vector<Message> messages;
};

class SearchModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Role { Section = Qt::UserRole + 1, IsChat, Hue, Name, Title, Text, Time };

    SearchModel(std::shared_ptr<const SearchData> data, QObject *parent);
    int rowCount(const QModelIndex &parent = {}) const override { return parent.isValid() ? 0 : int(chats.size() + messages.size()); }
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    void filter(const QString &query);
    const std::vector<int> &foundChats() const { return chats; }

private:
    std::shared_ptr<const SearchData> source;
    std::vector<int> chats, messages;
    QString query;
};

class PeopleModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Role { Name = Qt::UserRole + 1, Hue, Online };

    PeopleModel(std::shared_ptr<const SearchData> data, QObject *parent) : QAbstractListModel(parent), source(std::move(data)) {}
    int rowCount(const QModelIndex &parent = {}) const override { return parent.isValid() ? 0 : int(shown.size()); }
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override { return { { Name, "name" }, { Hue, "hue" }, { Online, "online" } }; }
    void show(const std::vector<int> &chats);

private:
    std::shared_ptr<const SearchData> source;
    std::vector<int> shown;
};
