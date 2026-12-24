#include "Script.h"
#include <glib.h>

static constexpr int chunk = 600;

Script::Script(const std::string &path) : file(path)
{
    if (!file) g_error("cannot read %s", path.c_str());
    std::string line, list;
    std::getline(file, line);
    const auto head = nlohmann::json::parse(line, [&](int depth, nlohmann::json::parse_event_t event, nlohmann::json &parsed) {
        if (event == nlohmann::json::parse_event_t::key && depth == 2) list = parsed;
        return !(event == nlohmann::json::parse_event_t::object_end && depth == 3 && records.take(list, parsed));
    });
    name = head.at("name");
    width = head.at("width");
    height = head.at("height");
}

void Script::readAhead()
{
    std::string line;
    for (int i = 0; i < chunk && std::getline(file, line); i++) {
        std::vector<Step> steps;
        for (auto &fields : nlohmann::json::parse(line)) {
            const std::string name = fields.at("do");
            Step step { name == "set" ? Step::Kind::Set : name == "insert" ? Step::Kind::Insert : name == "patch" ? Step::Kind::Patch : Step::Kind::Wheel };
            step.slot = fields.value("slot", "");
            if (fields.contains("value")) step.value = std::move(fields["value"]);
            step.at = fields.value("at", 0);
            step.dy = fields.value("dy", 0.0);
            steps.push_back(std::move(step));
        }
        ahead.push_back(std::move(steps));
    }
}

std::vector<Step> Script::next()
{
    if (ahead.empty()) readAhead();
    if (ahead.empty()) return {};
    auto steps = std::move(ahead.front());
    ahead.pop_front();
    return steps;
}
