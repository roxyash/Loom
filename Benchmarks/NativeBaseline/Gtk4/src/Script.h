#pragma once
#include "Records.h"
#include <deque>
#include <fstream>
#include <nlohmann/json.hpp>

struct Step {
    enum class Kind { Set, Insert, Patch, Wheel } kind;
    std::string slot;
    nlohmann::json value;
    int at = 0;
    double dy = 0;
};

class Script {
public:
    explicit Script(const std::string &path);

    std::string name;
    int width = 0, height = 0;
    Records records;
    std::vector<Step> next();
    void readAhead();

private:
    std::ifstream file;
    std::deque<std::vector<Step>> ahead;
};
