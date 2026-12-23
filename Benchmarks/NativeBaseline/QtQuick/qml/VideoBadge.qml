import QtQuick
import Baseline

Rectangle {
    id: root

    property alias text: duration.text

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
        font.pixelSize: 11
        font.weight: Font.Medium
        color: "white"
    }
}
