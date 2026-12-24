#pragma once
#include "Json.h"
#include <deque>
#include <fstream>

struct Step {
    enum class Kind { Set, Insert, Patch, Wheel } kind = Kind::Set;
    std::wstring slot;
    Json value;
    int at = 0;
    float dx = 0, dy = 0;
};

class Script {
public:
    explicit Script(const std::wstring &path);

    std::wstring name;
    int width = 0, height = 0;
    size_t count(std::wstring_view list) const {
        const char *at = seek(list);
        return at ? Json::count(at, head.data() + head.size()) : 0;
    }
    template <typename Body> void each(std::wstring_view list, Body &&body) const {
        if (const char *at = seek(list)) Json::each(at, head.data() + head.size(), body);
    }
    void dropState() { head = {}; }
    std::vector<Step> next();
    void readAhead();

private:
    const char *seek(std::wstring_view list) const {
        const char *at = head.data(), *end = at + head.size();
        return Json::member(at, end, L"state") && Json::member(at, end, list) ? at : nullptr;
    }

    std::ifstream file;
    std::string head;
    std::deque<std::vector<Step>> ahead;
};
