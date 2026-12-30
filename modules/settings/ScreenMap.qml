import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

// The screens as they stand on the desk, drawn small. Drag one to where it is.
Rectangle {
    id: root

    property string chosen: ""
    readonly property list<var> all: Desktop.screens
    readonly property list<var> standing: all.filter(s => !s.off && !s.mirror)
    readonly property rect around: {
        const left = Math.min(...standing.map(s => s.x)), top = Math.min(...standing.map(s => s.y));
        return Qt.rect(left, top, Math.max(...standing.map(s => s.x + s.w)) - left, Math.max(...standing.map(s => s.y + s.h)) - top);
    }
    // Room to drag one to any side.
    readonly property real ratio: standing.length === 0 ? 1 : Math.min(width * 0.62 / around.width, height * 0.45 / around.height)
    readonly property point origin: Qt.point((width - around.width * ratio) / 2, (height - around.height * ratio) / 2)
    property var landing: null // where the dragged one would go: { x, y, w, h }

    signal picked(name: string)

    implicitHeight: Theme.px(220)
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
                x = Qt.binding(() => root.origin.x + (modelData.x - root.around.x) * root.ratio + 2);
                y = Qt.binding(() => root.origin.y + (modelData.y - root.around.y) * root.ratio + 2);
            }
            function aim(): void {
                const at = { x: (x - 2 - root.origin.x) / root.ratio + root.around.x, y: (y - 2 - root.origin.y) / root.ratio + root.around.y, w: modelData.w, h: modelData.h };
                const spot = Desktop.snap(at, root.standing.filter(s => s.name !== modelData.name), 16 / root.ratio);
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
                    visible: card.height > Theme.px(56)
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
                    card.settle();
                    if (spot && (spot.x !== card.modelData.x || spot.y !== card.modelData.y))
                        Desktop.tryScreens({ [card.modelData.name]: { x: spot.x, y: spot.y } });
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
