import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

// The screens as they stand on the desk, drawn small. Drag one to where it is; that counts once it
// is applied. Until then, and after it, everything here stays where it was put.
Rectangle {
    id: root

    property string chosen: ""
    readonly property list<var> all: Desktop.screens
    readonly property list<var> standing: all.filter(s => !s.off && !s.mirror)
    property var draft: ({}) // places that are not in use yet, by name: { x, y }
    property bool sent: false // they are on their way
    readonly property bool moved: Object.keys(draft).length > 0 && !sent
    readonly property string makeup: JSON.stringify(standing.map(s => [s.name, s.w, s.h]))
    property var known: ({}) // where they stood at the last look
    property rect around: Qt.rect(0, 0, 1, 1) // what the map is centred on; only fit() changes it, or all moving as one
    // Room to drag one to any side of another, and the same size wherever they are.
    readonly property real ratio: standing.length === 0 ? 1 : Math.min(width / 3.2 / Math.max(...standing.map(s => s.w)), height / 3.1 / Math.max(...standing.map(s => s.h)), width * 0.94 / around.width, height * 0.94 / around.height)
    readonly property point origin: Qt.point((width - around.width * ratio) / 2, (height - around.height * ratio) / 2)
    property var landing: null // where the dragged one would go: { x, y, w, h }

    signal picked(name: string)

    function spotOf(s: var): var {
        const d = draft[s.name];
        return { name: s.name, x: d?.x ?? s.x, y: d?.y ?? s.y, w: s.w, h: s.h };
    }
    function fit(): void {
        const all = standing.map(spotOf);
        if (all.length === 0)
            return;
        const left = Math.min(...all.map(s => s.x)), top = Math.min(...all.map(s => s.y));
        around = Qt.rect(left, top, Math.max(...all.map(s => s.x + s.w)) - left, Math.max(...all.map(s => s.y + s.h)) - top);
    }
    // Only if one would hang over the edge of the map.
    function fitIfNeeded(): void {
        const out = standing.map(spotOf).some(s => {
            const x = origin.x + (s.x - around.x) * ratio, y = origin.y + (s.y - around.y) * ratio;
            return x < 0 || y < 0 || x + s.w * ratio > width || y + s.h * ratio > height;
        });
        if (out)
            fit();
    }
    function put(name: string, x: real, y: real): void {
        const next = Object.assign({}, draft);
        next[name] = { x: x, y: y };
        const asIs = standing.every(s => !next[s.name] || next[s.name].x === s.x && next[s.name].y === s.y);
        sent = false;
        draft = asIs ? {} : next;
        fitIfNeeded();
    }
    function use(): void {
        sent = true;
        Desktop.tryScreens(draft);
    }
    function putBack(): void {
        draft = {};
        fitIfNeeded();
    }
    // How far all of them are from where "from" has them, or null if not all as far.
    function shift(from: var): var {
        const by = standing.map(s => from[s.name] ? [s.x - from[s.name].x, s.y - from[s.name].y] : null);
        return by.length > 0 && by.every(b => b && Math.abs(b[0] - by[0][0]) < 2 && Math.abs(b[1] - by[0][1]) < 2) ? by[0] : null;
    }
    // After a look at the screens. The upper left one is at 0, 0, so moving one can give all of
    // them other numbers, while on the desk they stand as before.
    function follow(): void {
        const arrived = sent ? shift(Object.assign({}, known, draft)) : null;
        const by = arrived ?? shift(known);
        if (arrived || sent && !Desktop.trial) {
            sent = false;
            draft = {};
        }
        if (by) {
            around = Qt.rect(around.x + by[0], around.y + by[1], around.width, around.height);
            const next = {};
            for (const name in draft)
                next[name] = { x: draft[name].x + by[0], y: draft[name].y + by[1] };
            draft = next;
        }
        const now = {};
        standing.forEach(s => now[s.name] = { x: s.x, y: s.y });
        known = now;
        by ? fitIfNeeded() : fit();
    }

    onMakeupChanged: {
        draft = {};
        sent = false;
        known = {};
        follow();
    }
    onStandingChanged: follow()
    Component.onCompleted: follow()

    implicitHeight: Theme.px(250)
    radius: Theme.radius(18)
    bottomLeftRadius: Theme.radius(6)
    color: Theme.field
    clip: true

    Rectangle {
        visible: root.landing !== null
        x: root.origin.x + ((root.landing?.x ?? 0) - root.around.x) * root.ratio
        y: root.origin.y + ((root.landing?.y ?? 0) - root.around.y) * root.ratio
        width: (root.landing?.w ?? 0) * root.ratio
        height: (root.landing?.h ?? 0) * root.ratio
        radius: Theme.radius(10)
        color: Qt.alpha(Theme.accent, 0.2)
        border.width: 2
        border.color: Theme.accent
    }

    Repeater {
        model: ScriptModel {
            values: root.standing
            objectProp: "name"
        }

        Cut {
            id: card

            required property var modelData
            readonly property bool on: modelData.name === root.chosen

            z: area.drag.active ? 2 : 1
            width: modelData.w * root.ratio - 4
            height: modelData.h * root.ratio - 4
            round: 10
            tight: 4
            color: on ? Theme.accent : Qt.tint(Theme.field, Theme.tint(area.containsMouse ? 0.24 : 0.16))
            opacity: area.drag.active ? 0.8 : 1

            function settle(): void {
                x = Qt.binding(() => root.origin.x + (root.spotOf(modelData).x - root.around.x) * root.ratio + 2);
                y = Qt.binding(() => root.origin.y + (root.spotOf(modelData).y - root.around.y) * root.ratio + 2);
            }
            function aim(): void {
                const at = { x: (x - 2 - root.origin.x) / root.ratio + root.around.x, y: (y - 2 - root.origin.y) / root.ratio + root.around.y, w: modelData.w, h: modelData.h };
                const spot = Desktop.snap(at, root.standing.filter(s => s.name !== modelData.name).map(root.spotOf), 16 / root.ratio);
                root.landing = { x: spot.x, y: spot.y, w: at.w, h: at.h };
            }

            Component.onCompleted: settle()

            Column {
                anchors.centerIn: parent
                width: parent.width - Theme.px(12)

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.modelData.number
                    size: 20
                    color: card.on ? Theme.ink : Theme.text
                }
                Label {
                    width: parent.width
                    visible: card.height > Theme.px(52)
                    horizontalAlignment: Text.AlignHCenter
                    text: card.modelData.about
                    size: 13
                    color: card.on ? Theme.ink : Theme.sub
                    elide: Text.ElideRight
                }
            }
            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                drag.target: root.standing.length > 1 ? card : null
                onPressed: root.picked(card.modelData.name)
                onPositionChanged: if (drag.active)
                    card.aim()
                onReleased: {
                    const spot = root.landing;
                    root.landing = null;
                    if (spot)
                        root.put(card.modelData.name, spot.x, spot.y);
                    card.settle();
                }
                onCanceled: {
                    root.landing = null;
                    card.settle();
                }
            }
        }
    }

    // Those without a place of their own.
    Row {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Theme.px(10)
        spacing: Theme.px(6)

        Repeater {
            model: root.all.filter(s => s.off || s.mirror)

            Cut {
                id: chip

                required property var modelData
                readonly property bool on: modelData.name === root.chosen

                width: words.implicitWidth + Theme.px(22)
                height: Theme.px(30)
                round: 10
                tight: 4
                color: on ? Theme.accent : Theme.tint(0.12)

                Label {
                    id: words

                    anchors.centerIn: parent
                    text: `${chip.modelData.number}  ${chip.modelData.off ? "off" : "mirror"}`
                    size: 14
                    color: chip.on ? Theme.ink : Theme.sub
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(chip.modelData.name)
                }
            }
        }
    }
}
