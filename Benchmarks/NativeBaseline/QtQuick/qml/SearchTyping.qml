import QtQuick
import Baseline

Item {
    id: root

    Rectangle {
        id: field

        x: 12
        y: 8
        width: cancel.x - 20
        height: 34
        radius: 10
        color: Theme.surface

        StandIn {
            x: 10
            y: 10
            width: 14
            height: 14
        }

        Text {
            x: 30
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: runner.scene.query === "" ? "Search" : runner.scene.query
            color: runner.scene.query === "" ? Theme.secondary : Theme.text
            font.pixelSize: 14
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: runner.scene.total
            color: Theme.secondary
            font.pixelSize: 12
        }
    }

    Text {
        id: cancel

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 8
        height: 34
        verticalAlignment: Text.AlignVCenter
        text: "Cancel"
        color: Theme.accent
        font.pixelSize: 13
    }

    Flickable {
        id: people

        y: 50
        width: parent.width
        height: 82
        contentWidth: 24 + crowd.count * 78 - 14
        boundsBehavior: Flickable.StopAtBounds

        Repeater {
            id: crowd

            model: runner.scene.people

            Item {
                id: person

                required property int index
                required property string name
                required property int hue
                required property bool online

                x: 12 + index * 78
                width: 64
                height: 82
                visible: x + width > people.contentX && x < people.contentX + people.width

                Behavior on x {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.InOutQuad
                    }
                }

                Avatar {
                    x: 4
                    y: 2
                    width: 56
                    name: person.name
                    hue: person.hue
                    online: person.online
                }

                Text {
                    y: 62
                    width: 64
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: person.name
                    font.pixelSize: 11
                }
            }
        }
    }

    ListView {
        id: results

        y: 132
        width: parent.width
        height: parent.height - y
        clip: true
        reuseItems: true
        currentIndex: -1
        cacheBuffer: 0
        boundsBehavior: Flickable.StopAtBounds
        model: runner.scene.items

        PreciseWheel {
            view: results
        }

        FadingScrollBar {
            view: results
        }

        section.property: "section"
        section.labelPositioning: ViewSection.InlineLabels | ViewSection.CurrentLabelAtStart
        section.delegate: Rectangle {
            id: header

            required property string section

            width: ListView.view.width
            height: 27
            color: Theme.surface

            Text {
                x: 14
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: header.section
                color: Theme.secondary
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }

        delegate: Item {
            id: row

            required property bool isChat
            required property int hue
            required property string name
            required property string time
            required property formatted title
            required property formatted body
            readonly property real inset: isChat ? 7 : 8

            width: ListView.view.width
            height: Math.max(40, body.y + body.implicitHeight - inset) + 2 * inset

            Avatar {
                x: 14
                y: row.inset
                width: 40
                name: row.name
                hue: row.hue
            }

            FormattedText {
                id: title

                x: 64
                y: row.isChat ? row.inset + (40 - implicitHeight - 2 - body.implicitHeight) / 2 : row.inset
                content: row.title
                weight: Font.Medium
                pixelSize: 14
                maximumLines: 1
                maximumWidth: row.width - 78
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 14
                y: row.inset + 1
                text: row.time
                color: Theme.secondary
                font.pixelSize: 12
            }

            FormattedText {
                id: body

                x: 64
                y: title.y + title.implicitHeight + 2
                content: row.body
                color: Theme.secondary
                pixelSize: row.isChat ? 12 : 13
                maximumLines: row.isChat ? 1 : 3
                maximumWidth: row.width - 78
            }
        }
    }
}
