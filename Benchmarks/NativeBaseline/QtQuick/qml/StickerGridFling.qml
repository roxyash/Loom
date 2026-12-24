import QtQuick
import Baseline

Item {
    id: root

    readonly property var stickers: runner.scene.items

    Text {
        x: 12
        height: 40
        verticalAlignment: Text.AlignVCenter
        text: "Stickers"
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        height: 40
        verticalAlignment: Text.AlignVCenter
        text: runner.scene.total
        color: Theme.secondary
        font.pixelSize: 13
    }

    ListView {
        id: grid

        readonly property real cell: (width - 32) / 5

        x: 8
        y: 40
        width: parent.width - 16
        height: parent.height - 40
        clip: true
        model: root.stickers
        reuseItems: true
        currentIndex: -1
        cacheBuffer: 0
        boundsBehavior: Flickable.StopAtBounds

        PreciseWheel {
            view: grid
        }

        FadingScrollBar {
            view: grid
        }

        section.property: "section"
        section.labelPositioning: ViewSection.InlineLabels | ViewSection.CurrentLabelAtStart
        section.delegate: Item {
            id: header

            required property string section

            width: ListView.view.width
            height: 43

            Rectangle {
                width: parent.width
                height: 35
                color: Theme.background

                Text {
                    x: 6
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    text: header.section
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    y: 6
                    width: add.implicitWidth + 24
                    height: 23
                    radius: 11.5
                    color: Theme.accent

                    Text {
                        id: add

                        anchors.centerIn: parent
                        text: "ADD"
                        color: "white"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        delegate: Item {
            id: line

            required property int first
            required property int count
            property bool pooled: false

            width: grid.width
            height: 92

            ListView.onPooled: pooled = true
            ListView.onReused: pooled = false

            Repeater {
                model: 5

                Sticker {
                    id: sticker

                    required property int index
                    readonly property int tile: visible ? line.first + index : -1

                    x: index * (grid.cell + 8) + (grid.cell - 76) / 2
                    y: 4
                    width: 76
                    height: 76
                    visible: index < line.count
                    number: tile >= 0 ? root.stickers.hue(tile) : 0
                    scale: tile >= 0 && !line.pooled && runner.scene.pressed === root.stickers.identifier(tile) ? 1.3 : 1

                    Behavior on scale {
                        enabled: !line.pooled

                        NumberAnimation {
                            duration: 500
                            easing.type: Easing.OutBack
                        }
                    }
                }
            }
        }
    }
}
