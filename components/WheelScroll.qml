import QtQuick
import qs.config

// Scrolls a view directly, and lets it run on a little after a quick swipe. The view's
// own momentum could pull it back, so give it "interactive: false" and "pixelAligned: true".
WheelHandler {
    id: root

    required property Flickable view
    // The view rounds its place to whole pixels, which would swallow the small steps of a
    // slow finger, and only on the way up. So the exact place is kept here.
    property real place: 0
    property real speed: 0 // pixels a second, after the fingers left
    property list<var> recent: [] // steps of the last moment: { at, by }

    function move(by: real): bool {
        const last = Math.max(0, view.contentHeight + view.bottomMargin - view.height);
        const wanted = place + by;
        place = Math.max(view.originY, Math.min(view.originY + last, wanted));
        view.contentY = place;
        return place === wanted;
    }

    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        if (Touch.lifted(event.angleDelta) || event.angleDelta.y === 0)
            return;
        // Pixel deltas arrive in uneven lumps in a nested session; the angle is
        // always in proportion. One notch of a wheel, 120, is about one row.
        const by = -event.angleDelta.y / 2 * Config.theme.scale;
        const now = Date.now();
        glide.stop();
        if (Math.abs(view.contentY - place) > 1)
            place = view.contentY; // something else moved it
        move(by);
        if (event.angleDelta.y % 120 === 0) {
            recent = []; // a wheel has no fingers to lift
            lift.stop();
        } else {
            recent = [...recent.filter(s => now - s.at < 80), { at: now, by: by }];
            lift.restart();
        }
    }

    // Nothing says when the fingers leave, but the steps stop coming.
    readonly property Timer lift: Timer {
        interval: 40
        onTriggered: {
            const steps = root.recent;
            const time = steps.length > 2 ? steps[steps.length - 1].at - steps[0].at : 0;
            root.speed = time > 0 ? steps.slice(1).reduce((sum, s) => sum + s.by, 0) / time * 1000 : 0;
            root.recent = [];
            if (Math.abs(root.speed) > 200)
                glide.start();
        }
    }
    readonly property FrameAnimation glide: FrameAnimation {
        onTriggered: {
            const moved = Math.abs(root.view.contentY - root.place) <= 1 && root.move(root.speed * frameTime);
            root.speed *= Math.exp(-frameTime / 0.4);
            if (!moved || Math.abs(root.speed) < 20)
                stop();
        }
    }
}
