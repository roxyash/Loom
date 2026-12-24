#include "Runner.h"
#include "Sticker.h"
#include <QCoreApplication>
#include <QWheelEvent>
#include <QtQuick/private/qquickwindow_p.h>
#include <QtQuick/private/qsgrenderloop_p.h>

extern "C" __attribute__((weak)) void frame_meter_mark();

static constexpr int warmUp = 30;

Scene::Scene(Script &script, QObject *parent) : QObject(parent), name(script.name)
{
    const auto state = script.takeState();
    if (name == "media-grid-fling" || name == "media-grid-zoom" || name == "sticker-grid-fling") {
        std::vector<Tile> tiles;
        const auto items = state["items"].toArray();
        tiles.reserve(items.size());
        for (const auto &item : items) tiles.emplace_back(item.toObject());
        stickers = int(tiles.size());
        grid = new GridModel(name == "sticker-grid-fling" ? 5 : 10, std::move(tiles), this);
    } else if (name == "search-typing") {
        auto data = std::make_shared<SearchData>();
        for (const auto &item : state["chats"].toArray()) data->chats.emplace_back(item.toObject());
        for (const auto &item : state["messages"].toArray()) data->messages.emplace_back(item.toObject());
        search = new SearchModel(data, this);
        people = new PeopleModel(data, this);
        people->show(search->foundChats());
    } else if (name == "chat-fling-live" || name == "chat-stream-burst") {
        chat = new ChatModel(this);
        chat->load(state["messages"].toArray());
    } else {
        qFatal("no scene named %s", qPrintable(name));
    }
}

QAbstractItemModel *Scene::items() const
{
    if (grid) return grid;
    if (search) return search;
    return chat;
}

int Scene::total() const { return grid ? stickers : items()->rowCount(); }

void Scene::apply(const Step &step)
{
    if (step.kind == Step::Insert) return chat->insert(step.at, step.value.toObject());
    if (step.kind == Step::Patch) return chat->patch(step.at, step.value.toObject());
    if (step.slot == "answer") {
        answer = Formatted::spans(step.value.toArray());
        emit answerChanged();
        return;
    }
    if (step.slot == "picked") {
        QList<int> ids;
        for (const auto &id : step.value.toArray()) ids.append(id.toInt());
        picked = int(ids.size());
        grid->pick(ids);
    } else if (step.slot == "pressed") {
        pressed = step.value.toInt();
    } else if (step.slot == "columns") {
        columns = step.value.toInt();
    } else if (step.slot == "query") {
        query = step.value.toString();
        search->filter(query);
        people->show(search->foundChats());
    }
    emit changed();
}

Runner::Runner(Options options) : options(std::move(options)) {}

void Runner::open(const QString &name)
{
    script = std::make_unique<Script>(options.folder + "/" + name + ".jsonl");
    scene = std::make_unique<Scene>(*script, nullptr);
    if (!options.home) script->readAhead();
    emit sceneChanged();
}

void Runner::close()
{
    auto old = std::move(scene);
    script.reset();
    emit sceneChanged();
    old.release()->deleteLater();
}

void Runner::drive(QQuickWindow *shown)
{
    window = shown;
    QSGRenderLoop::instance()->animationDriver()->uninstall();
    clock.install();
    heartbeat.start();
    connect(window, &QQuickWindow::frameSwapped, this, &Runner::schedule, Qt::QueuedConnection);
    pacer.setSingleShot(true);
    pacer.setTimerType(Qt::PreciseTimer);
    connect(&pacer, &QTimer::timeout, this, &Runner::frame);
    since.start();
}

void Runner::schedule() { pacer.start(int(qMax<qint64>(0, options.pace - since.elapsed()))); }

void Runner::frame()
{
    since.restart();
    if (frame_meter_mark) frame_meter_mark();
    if (index >= options.frames + options.settle) return QCoreApplication::exit(0);
    if (index >= 0 && index < options.frames) {
        for (const auto &step : script->next()) {
            if (step.kind == Step::Wheel) wheel(step);
            else scene->apply(step);
        }
    }
    StickerSheets::shared()->show((index + warmUp) / 2);
    clock.moveTo(qRound64((index + warmUp) * 1000.0 / 120));
    index++;
    const auto *inside = QQuickWindowPrivate::get(window);
    if (inside->dirtyItemList || !inside->itemsToPolish.isEmpty()) window->update();
    else schedule();
}

void Runner::wheel(const Step &step)
{
    const auto phase = step.phase == 1 ? Qt::ScrollBegin : step.phase == 4 ? Qt::ScrollEnd : Qt::ScrollUpdate;
    const QPointF at(step.x, step.y);
    QWheelEvent event(at, window->mapToGlobal(at), QPoint(qRound(step.dx), qRound(step.dy)), {}, Qt::NoButton, Qt::NoModifier, phase, false, Qt::MouseEventSynthesizedBySystem);
    event.setTimestamp(quint64(clock.elapsed()) + 1);
    QCoreApplication::sendEvent(window, &event);
}
