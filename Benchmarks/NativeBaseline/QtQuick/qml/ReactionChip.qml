import QtQuick
import Baseline

Rectangle {
    id: root

    property string emoji
    property int count: 0
    property bool mine: false
    property bool animated: false
    property int previous: 0

    width: symbol.implicitWidth + number.implicitWidth + 20
    height: 22
    radius: 11
    color: mine ? Theme.accent : "#242481cc"

    onCountChanged: {
        if (animated && visible && previous > 0 && count > 0) {
            leaving.text = previous;
            number.side = count > previous ? -1 : 1;
            bounce.restart();
            push.restart();
        }
        previous = count;
    }

    Text {
        id: symbol

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: root.emoji
        font.pixelSize: 14

        ParallelAnimation {
            id: bounce

            SequentialAnimation {
                NumberAnimation {
                    target: symbol
                    property: "scale"
                    from: 1
                    to: 1.5
                    duration: 150
                }
                NumberAnimation {
                    target: symbol
                    property: "scale"
                    to: 0.9
                    duration: 150
                }
                NumberAnimation {
                    target: symbol
                    property: "scale"
                    to: 1
                    duration: 150
                }
            }

            SequentialAnimation {
                NumberAnimation {
                    target: symbol
                    property: "rotation"
                    from: 0
                    to: -14
                    duration: 150
                }
                NumberAnimation {
                    target: symbol
                    property: "rotation"
                    to: 10
                    duration: 150
                }
                NumberAnimation {
                    target: symbol
                    property: "rotation"
                    to: 0
                    duration: 150
                }
            }
        }
    }

    Text {
        id: number

        property int side: 1
        property real progress: 1

        x: symbol.x + symbol.implicitWidth + 4
        y: (parent.height - height) / 2 + side * height * (1 - progress)
        opacity: progress
        text: root.count
        color: root.mine ? "white" : Theme.accent
        font.pixelSize: 12
        font.weight: Font.Medium

        NumberAnimation on progress {
            id: push

            running: false
            from: 0
            to: 1
            duration: 200
            easing.type: Easing.OutQuad
        }
    }

    Text {
        id: leaving

        x: number.x
        y: (parent.height - height) / 2 - number.side * height * number.progress
        visible: number.progress < 1
        opacity: 1 - number.progress
        color: number.color
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
