#include "Script.h"
#include <stdexcept>

static constexpr int chunk = 600;

Script::Script(const std::wstring &path) : file(path, std::ios::binary) {
    if (!file || !std::getline(file, head)) throw std::runtime_error("cannot read the scene data");
    const auto value = [this](std::wstring_view key) {
        const char *at = head.data(), *end = at + head.size();
        return Json::member(at, end, key) ? Json::value(at, end) : Json();
    };
    name = value(L"name").string;
    width = value(L"width").integer();
    height = value(L"height").integer();
}

void Script::readAhead() {
    std::string line;
    for (int i = 0; i < chunk && std::getline(file, line); i++) {
        auto items = Json::parse(line);
        std::vector<Step> steps;
        steps.reserve(items.items.size());
        for (auto &item : items.items) {
            Step step;
            const auto &kind = item[L"do"].string;
            step.kind = kind == L"set" ? Step::Kind::Set : kind == L"insert" ? Step::Kind::Insert : kind == L"patch" ? Step::Kind::Patch : Step::Kind::Wheel;
            step.slot = item[L"slot"].string;
            step.at = item[L"at"].integer();
            step.dx = float(item[L"dx"].number);
            step.dy = float(item[L"dy"].number);
            for (auto &[key, value] : item.fields)
                if (key == L"value") step.value = std::move(value);
            steps.push_back(std::move(step));
        }
        ahead.push_back(std::move(steps));
    }
}

std::vector<Step> Script::next() {
    if (ahead.empty()) readAhead();
    if (ahead.empty()) return {};
    auto steps = std::move(ahead.front());
    ahead.pop_front();
    return steps;
}
