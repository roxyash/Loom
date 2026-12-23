import QtQuick
import Baseline

ShaderEffect {
    id: root

    property int number: 0
    property int hue: 0
    property vector4d radii: Qt.vector4d(14, 14, 14, 14)
    readonly property variant source: picture
    readonly property color fallback: Qt.hsla(hue % 360 / 360, 0.34, 0.76, 1)
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property real ready: picture.status === Image.Ready ? 1 : 0

    fragmentShader: "qrc:/shaders/rounded.frag.qsb"

    Image {
        id: picture

        readonly property int side: Math.floor(Math.max(root.width, root.height))

        width: side
        height: side
        visible: false
        asynchronous: true
        source: root.visible && side > 0 ? "image://photo/" + root.number : ""
        sourceSize: Qt.size(side, side)
    }
}
