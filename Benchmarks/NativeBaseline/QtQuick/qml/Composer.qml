import QtQuick
import Baseline

Rectangle {
    id: root

    required property string text

    width: parent.width
    height: 48
    color: Theme.background

    Repeater {
        model: [14, root.width - 64, root.width - 34]

        StandIn {
            required property real modelData

            x: modelData
            y: 14
            width: 20
            height: 20
        }
    }

    Text {
        x: 44
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        text: root.text
        color: Theme.secondary
        font.pixelSize: 14
    }
}
