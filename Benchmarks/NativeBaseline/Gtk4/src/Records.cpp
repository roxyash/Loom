#include "Records.h"
#include <nlohmann/json.hpp>

int photoNumber(const std::string &name)
{
    const auto colon = name.find(':');
    return colon == std::string::npos ? 0 : std::stoi(name.substr(colon + 1));
}

Tile::Tile(const nlohmann::json &fields)
    : id(fields.at("id")), hue(fields.at("hue")), photo(photoNumber(fields.at("photo"))), isHeader(fields.at("header")), isVideo(fields.at("video")), title(fields.at("title")), duration(fields.at("duration"))
{
}

Chat::Chat(const nlohmann::json &fields) : hue(fields.at("hue")), isOnline(fields.at("online")), title(fields.at("title")), text(fields.at("text")) {}

Message::Message(const nlohmann::json &fields) : hue(fields.at("hue")), sender(fields.at("sender")), text(fields.at("text")), time(fields.at("time")) {}

bool Records::take(const std::string &list, const nlohmann::json &fields)
{
    if (list == "items") tiles.emplace_back(fields);
    else if (list == "chats") chats.emplace_back(fields);
    else if (list == "messages") messages.emplace_back(fields);
    else return false;
    return true;
}
