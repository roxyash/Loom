import QtQuick
import Baseline

Item {
    id: root

    required property bool out
    required property bool head
    required property bool tail
    required property bool edited
    required property int hue
    required property string sender
    required property string time
    required property string quoteSender
    required property string quoteText
    required property formatted body
    required property var reactions
    property bool settled: false
    default property alias content: middle.data
    readonly property color ink: out ? "white" : Theme.text
    readonly property color faint: out ? "white" : Theme.secondary
    property bool plain: false
    property real bubbleWidth: 420
    readonly property real inset: head ? 8 : 2

    width: ListView.view.width
    height: Math.max(34, column.height + 16) + inset + 2

    Behavior on height {
        enabled: root.settled

        NumberAnimation {
            duration: 250
            easing.type: Easing.InOutQuad
        }
    }

    ListView.onPooled: settled = false
    ListView.onReused: settled = true
    Component.onCompleted: settled = true

    Avatar {
        x: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: 34
        visible: !root.out && root.tail
        name: root.sender
        hue: root.hue
    }

    ShaderEffect {
        readonly property vector4d radii: Qt.vector4d(18, 18, !root.out && root.tail ? 4 : 18, root.out && root.tail ? 4 : 18)
        readonly property color color: root.out ? Theme.accent : Theme.card
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property real margin: 6
        readonly property real sigma: 3

        x: bubble.x - margin
        y: bubble.y - margin
        width: bubble.width + 2 * margin
        height: bubble.height + 2 * margin
        visible: !root.plain
        fragmentShader: "qrc:/shaders/bubble.frag.qsb"
    }

    Item {
        id: bubble

        x: root.out ? parent.width - 12 - width : 54
        y: root.inset
        width: root.bubbleWidth
        height: parent.height - root.inset - 2

        Column {
            id: column

            x: 12
            y: 8
            width: root.bubbleWidth - 24
            spacing: 5

            Text {
                visible: !root.out && root.head
                height: 16
                text: root.sender
                color: Qt.hsla(root.hue / 360, 0.65, 0.45, 1)
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Rectangle {
                visible: root.quoteSender !== ""
                width: Math.min(root.bubbleWidth - 24, 16 + Math.max(quoteSender.implicitWidth, quoteText.implicitWidth))
                height: 39
                radius: 6
                color: root.out ? "#26ffffff" : "#1a2481cc"

                Rectangle {
                    width: 3
                    height: parent.height
                    color: root.out ? "white" : Theme.accent
                }

                Text {
                    id: quoteSender

                    x: 8
                    y: 4
                    height: 15
                    text: root.quoteSender
                    color: root.out ? "white" : Theme.accent
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Text {
                    id: quoteText

                    x: 8
                    y: 20
                    width: Math.min(implicitWidth, root.bubbleWidth - 40)
                    height: 15
                    elide: Text.ElideRight
                    text: root.quoteText
                    color: root.faint
                    font.pixelSize: 12
                }
            }

            Item {
                id: middle

                width: parent.width
                height: childrenRect.height
                visible: children.length > 0
            }

            FormattedText {
                id: words

                visible: root.body.text !== ""
                content: root.body
                color: root.ink
                accent: root.out ? "white" : Theme.accent
                pixelSize: 14
                maximumWidth: root.bubbleWidth - 24

                Loader {
                    active: words.spoilers.length > 0
                    sourceComponent: SpoilerDust {
                        areas: words.spoilers
                        color: root.ink

                        NumberAnimation on time {
                            from: 1
                            to: 1001
                            duration: 1000000
                            loops: Animation.Infinite
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: Math.max(13, root.reactions.length > 0 ? chips.height : 0)

                Flow {
                    id: chips

                    width: meta.x - 6
                    visible: root.reactions.length > 0
                    spacing: 5

                    Repeater {
                        model: 5

                        ReactionChip {
                            required property int index
                            readonly property var reaction: index < root.reactions.length ? root.reactions[index] : null

                            visible: reaction !== null
                            animated: root.settled
                            emoji: reaction ? reaction.emoji : ""
                            count: reaction ? reaction.count : 0
                            mine: reaction ? reaction.mine : false
                        }
                    }
                }

                StandIn {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.out
                    width: 9
                    height: 9
                }

                Text {
                    id: meta

                    anchors.right: parent.right
                    anchors.rightMargin: root.out ? 15 : 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.edited ? "edited  " + root.time : root.time
                    color: root.faint
                    font.pixelSize: 11
                }
            }
        }
    }
}
