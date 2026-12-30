import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Pictures as slanted slices side by side; the one in the middle opens up. Everything
// follows from "place", which need not be whole, so a finger can pull it along.
Item {
    id: root

    property list<var> pictures: []
    property int coming: 0 // places to hold for pictures on their way
    property int current: 0
    property real place: 0
    property string home: "" // on the desktop
    property string locked: "" // on the lock screen
    property string busy: "" // the one being fetched
    property string sharp: "" // the current one in full, once it is there
    property real reveal: 1
    readonly property real tall: height
    readonly property real wide: height * 1.36
    readonly property real narrow: height * 0.36
    readonly property real gap: height * 0.035
    readonly property real slant: 0.2
    readonly property int reach: Math.ceil((width - wide) / 2 / (narrow + gap)) + 2
    readonly property int middle: Math.round(place)
    readonly property int first: Math.max(0, middle - reach)

    signal moved // by hand
    signal picked
    signal nearEnd

    function step(by: int): void {
        select(current + by);
    }
    function select(index: int): void {
        current = Math.max(0, Math.min(pictures.length - 1, index));
        settle.to = current;
        settle.restart();
        moved();
        if (current > pictures.length - 8)
            nearEnd();
    }
    function jump(index: int): void {
        settle.stop();
        current = Math.max(0, Math.min(pictures.length - 1, index));
        place = current;
    }

    NumberAnimation {
        id: settle

        target: root
        property: "place"
        duration: 320
        easing.type: Easing.OutCubic
    }

    property list<var> recent: [] // steps of the last moment: { at, by }

    function pull(delta: point, sideways: bool): void {
        // A slanted swipe reaches both handlers; the one it is mostly along takes it.
        if (Math.abs(delta.x) > Math.abs(delta.y) !== sideways)
            return;
        const angle = sideways ? delta.x : delta.y;
        if (Touch.lifted(delta) || angle === 0 || pictures.length === 0)
            return;
        if (angle % 120 === 0) {
            step(-angle / 120); // a notch of a wheel is one picture
            return;
        }
        const by = -angle / 110, now = Date.now();
        settle.stop();
        place = Math.max(-0.3, Math.min(pictures.length - 0.7, place + by));
        recent = [...recent.filter(s => now - s.at < 80), { at: now, by: by }];
        const near = Math.max(0, Math.min(pictures.length - 1, middle));
        if (near !== current) {
            current = near;
            moved();
        }
        lift.restart();
    }

    // One handler only hears one direction.
    WheelHandler {
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.pull(event.angleDelta, false)
    }
    WheelHandler {
        target: null
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.pull(event.angleDelta, true)
    }
    // Nothing says when the fingers leave, but the steps stop coming.
    Timer {
        id: lift

        interval: 60
        onTriggered: {
            const steps = root.recent;
            const time = steps.length > 2 ? steps[steps.length - 1].at - steps[0].at : 0;
            const speed = time > 0 ? steps.slice(1).reduce((sum, s) => sum + s.by, 0) / time * 1000 : 0;
            root.recent = [];
            root.select(Math.round(root.place + speed * 0.16));
        }
    }

    Repeater {
        model: ScriptModel {
            objectProp: "id"
            values: [...root.pictures, ...Array.from({ length: root.coming }, (_, i) => ({ id: "coming:" + i, coming: true }))].slice(root.first, root.middle + root.reach + 1)
        }

        Item {
            id: slice

            required property var modelData
            required property int index
            readonly property int number: root.first + index
            readonly property real off: number - root.place
            readonly property real near: Math.max(0, 1 - Math.abs(off)) // 1 in the middle, 0 from the next one on
            readonly property bool coming: modelData.coming ?? false
            readonly property bool main: number === root.current && !coming
            readonly property bool twice: root.home === root.locked
            readonly property real lean: root.slant * height

            width: root.narrow + (root.wide - root.narrow) * near
            height: root.tall * (0.8 + 0.2 * near)
            x: root.width / 2 - width / 2 + (off * (root.narrow + root.gap) + Math.max(-1, Math.min(1, off)) * (root.wide - root.narrow) / 2) * (0.7 + 0.3 * root.reveal)
            y: (root.height - height) / 2
            z: near
            visible: x + width + lean > 0 && x - lean < root.width
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, -root.slant, 0, slice.lean / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }

            ClippingRectangle {
                anchors.fill: parent
                radius: Theme.radius(18)
                bottomLeftRadius: Theme.radius(6)
                color: slice.modelData.tone || Theme.field

                // Upright again, so that only the frame leans.
                Item {
                    x: -slice.lean / 2
                    width: parent.width + slice.lean
                    height: parent.height
                    transform: Matrix4x4 {
                        matrix: Qt.matrix4x4(1, root.slant, 0, -slice.lean / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                    }

                    component Picture: Image {
                        anchors.centerIn: parent
                        width: root.wide + root.slant * root.tall
                        height: parent.height
                        fillMode: Image.PreserveAspectCrop
                        verticalAlignment: slice.modelData.id === "stairs" ? Image.AlignTop : Image.AlignVCenter
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.quick
                            }
                        }
                    }

                    Skeleton {
                        anchors.fill: parent
                        tone: slice.coming ? Theme.field : Theme.tint(0)
                        on: slice.coming || small.status === Image.Loading
                    }
                    Picture {
                        id: small

                        source: slice.coming ? "" : slice.modelData.thumb ?? Wallpapers.thumbOf(slice.modelData.id)
                        sourceSize.width: 960
                    }
                    // What the web sends first is small; the one in the middle gets better.
                    Picture {
                        source: slice.main && slice.modelData.thumb ? root.sharp : ""
                        sourceSize.width: 1920
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: Theme.shade
                        opacity: (1 - slice.near) * (area.containsMouse ? 0.08 : Math.min(0.62, 0.26 + Math.abs(slice.off) * 0.06))

                        Behavior on opacity {
                            enabled: !settle.running
                            NumberAnimation {
                                duration: Theme.hover
                            }
                        }
                    }
                    // What it is, and where it is in use.
                    Row {
                        x: slice.lean + Theme.px(8)
                        y: Theme.px(10)
                        spacing: Theme.px(4)

                        Repeater {
                            model: [["play", slice.modelData.moving ?? false], ["home", slice.modelData.id === root.home], ["lock", slice.modelData.id === root.locked]].filter(b => b[1]).map(b => b[0])

                            Rectangle {
                                required property string modelData

                                width: Theme.px(26)
                                height: width
                                radius: Theme.radius(13)
                                color: Theme.solid

                                Icon {
                                    anchors.centerIn: parent
                                    name: parent.modelData
                                    size: 15
                                    color: Theme.accent
                                }
                            }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: root.busy !== "" && root.busy === slice.modelData.id
                        color: Qt.alpha(Theme.shade, 0.7)

                        Label {
                            anchors.centerIn: parent
                            text: "Getting it"
                            color: "#ffffff"
                        }
                    }
                }
            }
            Rectangle {
                anchors.fill: parent
                visible: slice.near > 0 && !slice.coming
                opacity: slice.near
                antialiasing: true
                color: "transparent"
                radius: Theme.radius(18)
                bottomLeftRadius: Theme.radius(6)
                border.width: Theme.px(3)
                border.color: Theme.accent
            }
            MouseArea {
                id: area

                anchors.fill: parent
                enabled: !slice.coming
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: slice.main ? root.picked() : root.select(slice.number)
            }
        }
    }
}
