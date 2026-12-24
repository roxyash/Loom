import QtQuick
import Baseline

Item {
    id: root

    property string text
    property int turn: 0

    function show() {
        const next = (turn + 1) % slots.model, slot = slots.itemAt(next);
        if (!slot)
            return;
        slot.text = text;
        turn = next;
    }

    onTextChanged: show()
    Component.onCompleted: show()

    Repeater {
        id: slots

        model: 6

        Text {
            required property int index

            height: root.height
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 14
            font.weight: Font.Medium
            visible: opacity > 0
            opacity: index === root.turn ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
}
