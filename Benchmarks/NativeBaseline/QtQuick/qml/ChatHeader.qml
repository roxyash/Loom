import QtQuick
import Baseline

Rectangle {
    id: root

    required property string title
    required property int hue
    property string status: "online"

    width: parent.width
    height: 56
    color: Theme.background

    StandIn {
        x: 14
        y: 19
        width: 12
        height: 18
    }

    Repeater {
        model: 3

        StandIn {
            required property int index

            x: root.width - 32 - index * 28
            y: 19
            width: 18
            height: 18
        }
    }

    Avatar {
        x: 36
        y: 10
        width: 36
        name: root.title
        hue: root.hue
        online: true
    }

    Text {
        x: 82
        y: 10
        text: root.title
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }

    Text {
        x: 82
        y: 30
        text: root.status
        color: Theme.secondary
        font.pixelSize: 12
    }
}
