import QtQuick

Rectangle {
    id: root

    required property Flickable view

    parent: view
    z: 1
    x: view.width - 9
    y: 3 + (view.height - 6 - height) * Math.max(0, Math.min(1, (view.contentY - view.originY) / Math.max(1, view.contentHeight - view.height)))
    width: 6
    height: Math.max(32, (view.height - 6) * view.height / Math.max(view.height, view.contentHeight))
    radius: 3
    color: "#80000000"
    opacity: 0
    visible: view.contentHeight > view.height

    Connections {
        target: root.view

        function onContentYChanged() {
            fade.restart();
        }
    }

    SequentialAnimation {
        id: fade

        PropertyAction {
            target: root
            property: "opacity"
            value: 0.7
        }
        PauseAnimation {
            duration: 900
        }
        NumberAnimation {
            target: root
            property: "opacity"
            to: 0
            duration: 300
        }
    }
}
