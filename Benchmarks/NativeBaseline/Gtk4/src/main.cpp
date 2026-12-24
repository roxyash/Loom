#include "Stage.h"
#include <limits>

namespace {

struct Home {
    GtkWindow *window;
    StageOptions options;
};

void homeOpen(Home *home) { gtk_window_set_child(home->window, stageNew(home->options)); }

void homeShow(Home *home)
{
    GtkWidget *button = gtk_button_new_with_label("Open the scene");
    gtk_widget_set_size_request(button, 300, 44);
    gtk_widget_set_halign(button, GTK_ALIGN_START);
    gtk_widget_set_valign(button, GTK_ALIGN_START);
    gtk_widget_set_margin_start(button, 24);
    gtk_widget_set_margin_top(button, 60);
    g_signal_connect_swapped(button, "clicked", G_CALLBACK(homeOpen), home);
    gtk_window_set_child(home->window, button);
}

gboolean homeKey(GtkEventControllerKey *, guint key, guint, GdkModifierType, Home *home)
{
    if (key != GDK_KEY_Escape) return FALSE;
    homeShow(home);
    return TRUE;
}

}

int main(int argc, char **argv)
{
    StageOptions options;
    char *scene = nullptr, *data = nullptr;
    gboolean fromHome = FALSE;
    const GOptionEntry entries[] = {
        { "scene", 0, 0, G_OPTION_ARG_STRING, &scene, "Scene to play", "NAME" },
        { "data", 0, 0, G_OPTION_ARG_FILENAME, &data, "Folder written by SceneExporter", "FOLDER" },
        { "frames", 0, 0, G_OPTION_ARG_INT, &options.frames, "Measured frames", "COUNT" },
        { "settle", 0, 0, G_OPTION_ARG_INT, &options.settle, "Frames after the script", "COUNT" },
        { "home", 0, 0, G_OPTION_ARG_NONE, &fromHome, "Open a start page, the scene opens by a click and closes by Escape", nullptr },
        {},
    };
    GError *error = nullptr;
    GOptionContext *context = g_option_context_new(nullptr);
    g_option_context_add_main_entries(context, entries, nullptr);
    if (!g_option_context_parse(context, &argc, &argv, &error)) g_error("%s", error->message);
    g_option_context_free(context);
    if (!scene || !data) g_error("--scene and --data are needed");
    options.scene = scene;
    options.folder = data;
    g_free(scene);
    g_free(data);

    gtk_init();
    GtkCssProvider *style = gtk_css_provider_new();
    gtk_css_provider_load_from_string(style, (std::string("window { background: ") + Theme::backgroundName + "; }").c_str());
    gtk_style_context_add_provider_for_display(gdk_display_get_default(), GTK_STYLE_PROVIDER(style), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
    g_object_unref(style);

    GtkWidget *window = gtk_window_new();
    int width = 960, height = 1360;
    Home home { GTK_WINDOW(window), options };
    if (fromHome) {
        home.options.settle = std::numeric_limits<int>::max() - options.frames;
        GtkEventController *keys = gtk_event_controller_key_new();
        g_signal_connect(keys, "key-pressed", G_CALLBACK(homeKey), &home);
        gtk_widget_add_controller(window, keys);
        homeShow(&home);
    } else {
        GtkWidget *stage = stageNew(options);
        stageSize(stage, &width, &height);
        gtk_window_set_child(GTK_WINDOW(window), stage);
    }
    gtk_window_set_title(GTK_WINDOW(window), options.scene.c_str());
    gtk_window_set_decorated(GTK_WINDOW(window), FALSE);
    gtk_window_set_default_size(GTK_WINDOW(window), width, height);
    GMainLoop *loop = g_main_loop_new(nullptr, FALSE);
    g_signal_connect_swapped(window, "destroy", G_CALLBACK(g_main_loop_quit), loop);
    gtk_window_present(GTK_WINDOW(window));
    g_main_loop_run(loop);
    g_main_loop_unref(loop);
}
