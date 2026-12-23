import QtQuick
import Baseline

Item {
    id: root

    width: 21
    height: 5

    Repeater {
        model: 3

        Rectangle {
            id: dot

            required property int index
            readonly property real turn: (clock.time / 0.9 + index * 0.15 / 0.9) % 1
            readonly property real strength: turn < 0.5 ? turn * 2 : 2 - turn * 2

            x: index * 8
            width: 5
            height: 5
            radius: 2.5
            color: Theme.accent
            opacity: 0.3 + 0.7 * strength
            scale: 0.8 + 0.3 * strength
        }
    }

    QtObject {
        id: clock

        property real time: 0

        NumberAnimation on time {
            from: 0
            to: 900
            duration: 900000
            loops: Animation.Infinite
        }
    }
}
