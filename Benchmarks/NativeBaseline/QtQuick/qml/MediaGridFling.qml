import QtQuick
import Baseline

Item {
    id: root

    readonly property var gallery: runner.scene.items

    ListView {
        id: grid

        readonly property real cell: (width - 18) / 10

        anchors.fill: parent
        model: root.gallery
        reuseItems: true
        cacheBuffer: 0
        boundsBehavior: Flickable.StopAtBounds
        layer.enabled: true

        PreciseWheel {
            view: grid
        }

        FadingScrollBar {
            view: grid
        }

        section.property: "section"
        section.labelPositioning: ViewSection.InlineLabels
        section.delegate: Item {
            id: header

            required property string section

            width: ListView.view.width
            height: 34

            Rectangle {
                width: parent.width
                height: 32
                color: Theme.background
                opacity: 0.94
            }

            Text {
                x: 12
                y: 8
                height: 16
                verticalAlignment: Text.AlignVCenter
                text: header.section
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
        }

        delegate: Item {
            id: line

            required property int first
            required property int count
            required property int picked

            width: grid.width
            height: grid.cell + 2

            Repeater {
                model: 10

                MediaTile {
                    required property int index

                    x: index * (grid.cell + 2)
                    width: grid.cell
                    height: grid.cell
                    visible: index < line.count
                    tile: visible ? line.first + index : -1
                    selected: (line.picked >> index) & 1
                    gallery: root.gallery
                }
            }
        }
    }

    BackdropBar {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 12
        height: 48
        source: grid

        Text {
            x: 18
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: runner.scene.picked + " selected"
            font.pixelSize: 14
            font.weight: Font.Medium
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 18
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: "Share"
            font.pixelSize: 13
            color: Theme.accent
        }
    }
}
