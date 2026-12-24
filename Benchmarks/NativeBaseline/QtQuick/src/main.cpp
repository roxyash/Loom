#include "Pictures.h"
#include "Runner.h"
#include "Sticker.h"
#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addOptions({ { "scene", "Scene to play", "name" }, { "data", "Folder written by SceneExporter", "folder" },
                        { "frames", "Measured frames", "count", "240" }, { "settle", "Frames after the script", "count", "620" }, { "pace", "Least time from frame to frame", "milliseconds", "0" }, { "home", "Open a start page and no scene" } });
    parser.process(app);

    QFont font;
    font.setFamilies({ "Inter", "DejaVu Sans", "Noto Color Emoji" });
    font.setPixelSize(13);
    font.setHintingPreference(QFont::PreferNoHinting);
    app.setFont(font);
    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);
    QQuickWindow::setGraphicsApi(QSGRendererInterface::Vulkan);

    const QString scene = parser.value("scene");
    auto pictures = std::make_shared<Pictures>(parser.value("data") + "/pictures", parser.isSet("home") || scene.startsWith("sticker") || scene.startsWith("chat"));
    StickerSheets::shared()->setPictures(pictures);
    Runner runner({ parser.value("scene"), parser.value("data"), parser.value("frames").toInt(), parser.value("settle").toInt(), parser.value("pace").toInt(), parser.isSet("home") });
    const QSize size = parser.isSet("home") ? QSize(960, 1360) : QSize();
    if (!parser.isSet("home")) runner.open(parser.value("scene"));

    QQmlApplicationEngine engine;
    engine.addImageProvider("photo", new PhotoProvider(pictures));
    engine.addImageProvider("wallpaper", new WallpaperProvider(pictures));
    engine.rootContext()->setContextProperty("runner", &runner);
    engine.addImportPath("qrc:/qt/qml");
    engine.load(QUrl("qrc:/qt/qml/Baseline/qml/Main.qml"));
    if (engine.rootObjects().isEmpty()) return 1;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    window->resize(size.isValid() ? size : runner.sceneSize());
    if (!parser.isSet("home")) runner.drive(window);
    window->show();
    return app.exec();
}
