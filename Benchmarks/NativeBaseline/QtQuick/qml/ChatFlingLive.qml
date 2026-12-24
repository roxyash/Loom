import QtQuick
import Baseline

Item {
    id: root

    Image {
        anchors.fill: parent
        source: "image://wallpaper/thread"
    }

    ListView {
        id: thread

        property bool follows: true

        y: 56
        width: parent.width
        height: parent.height - 104
        clip: true
        reuseItems: true
        currentIndex: -1
        cacheBuffer: 0
        boundsBehavior: Flickable.StopAtBounds
        model: runner.scene.items

        Component.onCompleted: positionViewAtEnd()
        onContentYChanged: follows = atYEnd
        onCountChanged: {
            if (follows)
                positionViewAtEnd();
        }

        PreciseWheel {
            view: thread
        }

        FadingScrollBar {
            view: thread
        }

        section.property: "day"
        section.labelPositioning: ViewSection.InlineLabels | ViewSection.CurrentLabelAtStart
        section.delegate: Item {
            id: header

            required property string section

            width: ListView.view.width
            height: 35

            Rectangle {
                anchors.centerIn: parent
                width: title.implicitWidth + 20
                height: 23
                radius: 11.5
                color: "#59000000"

                Text {
                    id: title

                    anchors.centerIn: parent
                    text: header.section
                    color: "white"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }

        delegate: MessageDelegates {}
    }

    ChatHeader {
        title: "Weekend plans"
        hue: 210
    }

    Composer {
        anchors.bottom: parent.bottom
        text: "Message"
    }
}
