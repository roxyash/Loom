import QtQuick
import Baseline

Item {
    id: root

    property string name
    property int hue: 0
    property bool online: false

    height: width

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        antialiasing: true
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.hsla(root.hue / 360, 0.7, 0.62, 1)
            }
            GradientStop {
                position: 1
                color: Qt.hsla((root.hue + 24) % 360 / 360, 0.72, 0.48, 1)
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.name.charAt(0)
        color: "white"
        font.pixelSize: Math.round(root.width * 0.42)
        font.weight: Font.DemiBold
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root.online
        width: 14
        height: 14
        radius: 7
        color: Theme.green
        border.width: 2
        border.color: Theme.background
    }
}
