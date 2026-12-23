import QtQuick
import Baseline

Item {
    id: root

    required property Item source
    readonly property real step: 8

    ShaderEffect {
        id: small

        readonly property variant source: root.source
        readonly property vector4d area: Qt.vector4d(root.x / root.source.width, root.y / root.source.height, root.width / root.source.width, root.height / root.source.height)
        readonly property vector2d texel: Qt.vector2d(1 / root.source.width, 1 / root.source.height)

        width: Math.ceil(root.width / root.step)
        height: Math.ceil(root.height / root.step)
        visible: false
        layer.enabled: true
        fragmentShader: "qrc:/shaders/shrink.frag.qsb"
    }

    ShaderEffect {
        id: across

        readonly property variant source: small
        readonly property vector2d along: Qt.vector2d(1 / width, 0)
        readonly property real sigma: 3

        width: small.width
        height: small.height
        visible: false
        layer.enabled: true
        fragmentShader: "qrc:/shaders/blur.frag.qsb"
    }

    ShaderEffect {
        id: down

        readonly property variant source: across
        readonly property vector2d along: Qt.vector2d(0, 1 / height)
        readonly property real sigma: 3

        width: small.width
        height: small.height
        visible: false
        layer.enabled: true
        layer.smooth: true
        fragmentShader: "qrc:/shaders/blur.frag.qsb"
    }

    ShaderEffect {
        readonly property variant source: down
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property real radius: 24
        readonly property real saturation: 1.8

        anchors.fill: parent
        fragmentShader: "qrc:/shaders/backdrop.frag.qsb"
    }
}
