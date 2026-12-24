import QtQuick
import Baseline

Window {
    title: runner.scene ? runner.scene.name : "Native baseline"
    color: Theme.background
    flags: Qt.FramelessWindowHint

    Shortcut {
        sequence: "Escape"
        onActivated: runner.close()
    }

    Loader {
        anchors.fill: parent
        source: runner.scene ? ({
            "media-grid-fling": "MediaGridFling.qml",
            "media-grid-zoom": "MediaGridZoom.qml",
            "search-typing": "SearchTyping.qml",
            "sticker-grid-fling": "StickerGridFling.qml",
            "chat-fling-live": "ChatFlingLive.qml",
            "chat-stream-burst": "ChatStreamBurst.qml"
        })[runner.scene.name] : "Home.qml"
    }
}
