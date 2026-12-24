#include "Stage.h"

extern "C" __attribute__((weak)) void frame_meter_mark();

namespace {

constexpr int warmUp = 30;
constexpr double rate = 120;

class Player {
public:
    Player(GtkWidget *widget, StageOptions options)
        : options(std::move(options)), script(this->options.folder + "/" + this->options.scene + ".jsonl"), pictures(this->options.folder + "/pictures", [this, widget] {
              scene->pictureArrived();
              gtk_widget_queue_draw(widget);
          }),
          scene(Scene::open(script.name, { script.records, pictures, gtk_widget_get_pango_context(widget), double(script.width), double(script.height) })), widget(widget)
    {
        script.readAhead();
    }

    bool step()
    {
        if (frame_meter_mark) frame_meter_mark();
        if (index >= options.frames + options.settle) return false;
        if (index >= 0 && index < options.frames) {
            for (const auto &step : script.next()) {
                if (step.kind == Step::Kind::Wheel) scene->scroll(step.dy);
                else scene->apply(step);
            }
        }
        if (scene->advance((index + warmUp) / rate)) gtk_widget_queue_draw(widget);
        index++;
        return true;
    }

    NodeHandle draw() { return scene->draw(); }

    int width() const { return script.width; }
    int height() const { return script.height; }

private:
    StageOptions options;
    Script script;
    Pictures pictures;
    std::unique_ptr<Scene> scene;
    GtkWidget *widget;
    int index = -warmUp;
};

struct Stage {
    GtkWidget parent;
    Player *player;
};

struct StageClass {
    GtkWidgetClass parent;
};

G_DEFINE_TYPE(Stage, stage, GTK_TYPE_WIDGET)

void stageFinalize(GObject *object)
{
    delete reinterpret_cast<Stage *>(object)->player;
    G_OBJECT_CLASS(stage_parent_class)->finalize(object);
}

void stageSnapshot(GtkWidget *widget, GtkSnapshot *snapshot)
{
    const auto node = reinterpret_cast<Stage *>(widget)->player->draw();
    gtk_snapshot_append_node(snapshot, node.get());
}

void stage_class_init(StageClass *type)
{
    G_OBJECT_CLASS(type)->finalize = stageFinalize;
    GTK_WIDGET_CLASS(type)->snapshot = stageSnapshot;
}

void stage_init(Stage *) {}

gboolean stageTick(GtkWidget *widget, GdkFrameClock *, gpointer)
{
    if (reinterpret_cast<Stage *>(widget)->player->step()) return G_SOURCE_CONTINUE;
    gtk_window_destroy(GTK_WINDOW(gtk_widget_get_root(widget)));
    return G_SOURCE_REMOVE;
}

}

GtkWidget *stageNew(StageOptions options)
{
    auto *widget = GTK_WIDGET(g_object_new(stage_get_type(), nullptr));
    reinterpret_cast<Stage *>(widget)->player = new Player(widget, std::move(options));
    gtk_widget_add_tick_callback(widget, stageTick, nullptr, nullptr);
    return widget;
}

void stageSize(GtkWidget *stage, int *width, int *height)
{
    const auto *player = reinterpret_cast<Stage *>(stage)->player;
    *width = player->width();
    *height = player->height();
}
