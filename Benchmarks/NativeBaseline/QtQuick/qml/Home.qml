import QtQuick
import Baseline

Item {
    focus: true

    Column {
        x: 24
        y: 24
        spacing: 12

        Text {
            text: "Native baseline"
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }

        Rectangle {
            width: 300
            height: 44
            radius: 10
            color: Theme.card

            Text {
                anchors.centerIn: parent
                text: "Open the chat"
                font.pixelSize: 14
            }

            TapHandler {
                onTapped: runner.open("chat-fling-live")
            }
        }
    }
}
