#pragma once
#include "Models.h"
#include "Pictures.h"
#include "Script.h"
#include "SearchModel.h"
#include <QAbstractAnimation>
#include <QAnimationDriver>
#include <QElapsedTimer>
#include <QQuickWindow>
#include <QTimer>
#include <memory>

class FrameClock : public QAnimationDriver {
public:
    void moveTo(qint64 milliseconds)
    {
        time = milliseconds;
        advanceAnimation();
    }
    qint64 elapsed() const override { return time; }

private:
    qint64 time = 0;
};

class Heartbeat : public QAbstractAnimation {
public:
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int) override {}
};

class Scene : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString name MEMBER name CONSTANT)
    Q_PROPERTY(QAbstractItemModel *items READ items CONSTANT)
    Q_PROPERTY(QAbstractItemModel *people READ peopleModel CONSTANT)
    Q_PROPERTY(int total READ total NOTIFY changed)
    Q_PROPERTY(int picked MEMBER picked NOTIFY changed)
    Q_PROPERTY(int pressed MEMBER pressed NOTIFY changed)
    Q_PROPERTY(int columns MEMBER columns NOTIFY changed)
    Q_PROPERTY(QString query MEMBER query NOTIFY changed)
    Q_PROPERTY(Formatted answer MEMBER answer NOTIFY answerChanged)
public:
    Scene(Script &script, QObject *parent);
    void apply(const Step &step);
    QAbstractItemModel *items() const;
    QAbstractItemModel *peopleModel() const { return people; }
    int total() const;

signals:
    void answerChanged();
    void changed();

private:
    QString name, query;
    Formatted answer;
    int picked = 0, pressed = -1, stickers = 0, columns = 4;
    GridModel *grid = nullptr;
    ChatModel *chat = nullptr;
    SearchModel *search = nullptr;
    PeopleModel *people = nullptr;
};

class Runner : public QObject {
    Q_OBJECT
    Q_PROPERTY(Scene *scene READ current NOTIFY sceneChanged)
public:
    struct Options {
        QString scene, folder;
        int frames = 240, settle = 620, pace = 0;
        bool home = false;
    };

    explicit Runner(Options options);
    Scene *current() const { return scene.get(); }
    Q_INVOKABLE void open(const QString &name);
    Q_INVOKABLE void close();
    void drive(QQuickWindow *window);
    QSize sceneSize() const { return script->size; }

signals:
    void sceneChanged();

private:
    void frame();
    void schedule();
    void wheel(const Step &step);

    Options options;
    std::unique_ptr<Script> script;
    std::unique_ptr<Scene> scene;
    FrameClock clock;
    Heartbeat heartbeat;
    QQuickWindow *window = nullptr;
    QTimer pacer;
    QElapsedTimer since;
    int index = -30;
};
