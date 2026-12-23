import QtQuick

WheelHandler {
    required property Flickable view

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        const top = view.originY, bottom = top + Math.max(0, view.contentHeight - view.height);
        view.contentY = Math.max(top, Math.min(bottom, view.contentY - event.pixelDelta.y));
    }
}
