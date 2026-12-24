import QtQuick
import Baseline

Item {
    Image {
        anchors.fill: parent
        source: "image://wallpaper/thread"
    }

    ListView {
        id: thread

        property bool follows: true

        function follow() {
            if (follows)
                positionViewAtEnd();
        }

        y: 56
        width: parent.width
        height: parent.height - 104
        clip: true
        reuseItems: true
        currentIndex: -1
        cacheBuffer: 0
        boundsBehavior: Flickable.StopAtBounds
        model: runner.scene.items
        delegate: MessageDelegates {
            bubbleWidth: 440
        }

        Component.onCompleted: positionViewAtEnd()
        onMovementEnded: follows = atYEnd
        onCountChanged: follow()
        onContentHeightChanged: follow()

        PreciseWheel {
            view: thread
        }

        footer: Item {
            id: footer

            width: ListView.view.width
            height: answer.height + 8

            Avatar {
                x: 12
                y: parent.height - 38
                width: 34
                name: "Assistant"
                hue: 150
            }

            Rectangle {
                id: answer

                x: 54
                y: 4
                width: Math.max(words.implicitWidth, dots.width) + 24
                height: words.implicitHeight + 27
                radius: 18
                color: Theme.card

                StreamedText {
                    id: words

                    x: 12
                    y: 8
                    pixelSize: 14
                    maximumWidth: 416
                    content: runner.scene.answer
                    visibleTop: thread.contentY - footer.y - 12
                    visibleBottom: visibleTop + thread.height
                }

                TypingDots {
                    id: dots

                    x: 12
                    y: parent.height - 13
                }
            }
        }
    }

    ChatHeader {
        title: "Assistant"
        status: "typing…"
        hue: 150
    }

    Composer {
        anchors.bottom: parent.bottom
        text: "Ask anything"
    }
}
