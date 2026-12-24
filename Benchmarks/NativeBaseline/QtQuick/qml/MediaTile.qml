import QtQuick
import Baseline

Item {
    id: root

    required property var gallery
    property int tile: -1
    property bool selected: false
    readonly property bool isVideo: tile >= 0 && gallery.video(tile)

    Rectangle {
        anchors.fill: parent
        visible: photo.status !== Image.Ready
        color: root.tile >= 0 ? root.gallery.fallback(root.tile) : "transparent"
    }

    Image {
        id: photo

        anchors.fill: parent
        asynchronous: true
        source: root.tile >= 0 ? "image://photo/" + root.gallery.photo(root.tile) : ""
        sourceSize.width: Math.floor(width)
        sourceSize.height: Math.floor(width)
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 5
        visible: root.isVideo
        width: 12 + duration.implicitWidth + 10
        height: 18
        radius: 8
        color: "#80000000"

        StandIn {
            x: 6
            y: 5
            width: 7
            height: 8
        }

        Text {
            id: duration

            x: 16
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.isVideo ? root.gallery.duration(root.tile) : ""
            font.pixelSize: 11
            font.weight: Font.Medium
            color: "white"
        }
    }

    Loader {
        anchors.fill: parent
        active: root.selected
        sourceComponent: Rectangle {
            color: "#40000000"

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                width: 22
                height: 22
                radius: 11
                color: Theme.accent
                border.color: "white"
                border.width: 1.5

                StandIn {
                    anchors.centerIn: parent
                    width: 10
                    height: 10
                }
            }
        }
    }
}
