#include "Script.h"
#include <QJsonDocument>

static constexpr int chunk = 600;

Script::Script(const QString &path) : file(path)
{
    if (!file.open(QIODevice::ReadOnly)) qFatal("cannot read %s", qPrintable(path));
    const auto head = QJsonDocument::fromJson(file.readLine()).object();
    name = head["name"].toString();
    size = QSize(head["width"].toInt(), head["height"].toInt());
    frames = head["frames"].toInt();
    state = head["state"].toObject();
}

void Script::readAhead()
{
    for (int i = 0; i < chunk && !file.atEnd(); i++) {
        const auto items = QJsonDocument::fromJson(file.readLine()).array();
        std::vector<Step> steps;
        steps.reserve(items.size());
        for (const auto &item : items) {
            const auto fields = item.toObject();
            const auto name = fields["do"].toString();
            Step step { name == "set" ? Step::Set : name == "insert" ? Step::Insert : name == "patch" ? Step::Patch : Step::Wheel, fields["slot"].toString(), fields["value"] };
            step.at = fields["at"].toInt();
            step.dx = fields["dx"].toDouble();
            step.dy = fields["dy"].toDouble();
            step.x = fields["x"].toDouble();
            step.y = fields["y"].toDouble();
            step.phase = fields["phase"].toInt();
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
