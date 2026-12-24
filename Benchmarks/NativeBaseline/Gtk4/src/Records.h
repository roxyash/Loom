#pragma once
#include <nlohmann/json_fwd.hpp>
#include <string>
#include <vector>

struct Tile {
    int id = 0, hue = 0, photo = 0;
    bool isHeader = false, isVideo = false;
    std::string title, duration;

    explicit Tile(const nlohmann::json &fields);
};

struct Chat {
    int hue = 0;
    bool isOnline = false;
    std::string title, text;

    explicit Chat(const nlohmann::json &fields);
};

struct Message {
    int hue = 0;
    std::string sender, text, time;

    explicit Message(const nlohmann::json &fields);
};

struct Records {
    std::vector<Tile> tiles;
    std::vector<Chat> chats;
    std::vector<Message> messages;

    bool take(const std::string &list, const nlohmann::json &fields);
};

int photoNumber(const std::string &name);
