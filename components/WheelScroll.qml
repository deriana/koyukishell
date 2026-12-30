import QtQuick
import qs.config

// Scrolls a view directly. Its own scrolling has momentum that could pull it
// back, so give the view "interactive: false" and "pixelAligned: true".
WheelHandler {
    required property Flickable view

    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        // Pixel deltas arrive in uneven lumps in a nested session; the angle is
        // always in proportion. One notch of a wheel, 120, is about one row.
        const by = event.angleDelta.y / 2 * Config.theme.scale;
        const last = Math.max(0, view.contentHeight + view.bottomMargin - view.height);
        view.contentY = Math.max(view.originY, Math.min(view.originY + last, view.contentY - by));
    }
}
