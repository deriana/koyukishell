import QtQuick
import qs.config
import qs.components
import qs.services

// A picture over the whole screen, as it would be on the desktop. A new one loads out of
// sight, then fades over the one before.
Item {
    id: root

    property string wanted: ""
    property bool upward: false // keep the upper edge in view
    property string video: ""
    property bool upperShown: false

    function turn(): void {
        const next = upperShown ? lower : upper;
        if (wanted === "" || (upperShown ? upper : lower).source.toString() === wanted)
            return;
        next.high = upward;
        if (next.source.toString() === wanted && next.status === Image.Ready)
            upperShown = !upperShown;
        else
            next.source = wanted;
    }
    // Without the fade, for the start.
    function start(url: string, high: bool): void {
        lower.high = high;
        lower.source = url;
        upperShown = false;
    }

    onWantedChanged: turn()

    component Picture: Image {
        property bool high: false

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        verticalAlignment: high ? Image.AlignTop : Image.AlignVCenter
        sourceSize.width: Math.max(1, root.width * Screen.devicePixelRatio)
        asynchronous: true
        cache: false
    }

    Picture {
        id: lower

        onStatusChanged: if (status === Image.Ready && root.upperShown && source.toString() === root.wanted)
            root.upperShown = false
    }
    Picture {
        id: upper

        opacity: root.upperShown ? 1 : 0
        onStatusChanged: if (status === Image.Ready && !root.upperShown && source.toString() === root.wanted)
            root.upperShown = true

        Behavior on opacity {
            NumberAnimation {
                duration: 280
                easing.type: Easing.InOutQuad
            }
        }
    }
    MovingPicture {
        anchors.fill: parent
        source: root.video
    }
}
