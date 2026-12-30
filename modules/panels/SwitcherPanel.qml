import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// The open windows in a row, while Alt is held.
PanelWindow {
    id: root

    readonly property bool shown: Panels.open === "switcher"
    readonly property int count: Switcher.windows.length
    readonly property real gap: Theme.px(10)
    readonly property real header: Theme.px(40)
    // As many in a row as fit; smaller once there are more than two rows.
    readonly property int columns: Math.max(1, Math.min(count, count > 10 ? 7 : 5))
    readonly property int rows: Math.max(1, Math.ceil(count / columns))
    readonly property real cellWidth: Math.min(Theme.px(count > 10 ? 210 : 270), (width - Theme.px(140)) / columns - gap)
    readonly property real cellHeight: Math.min(header + cellWidth * 0.62, (height - Theme.px(120)) / rows - gap)
    property var rest: null // where the pointer lay when this opened

    screen: Panels.screen
    visible: shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "green-hour-switcher"
    BackgroundEffect.blurRegion: GlassRegion {
        card: board
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: if (shown) {
        rest = null;
        keys.forceActiveFocus();
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Switcher.stop()
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => {
            const steps = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -root.columns, [Qt.Key_Down]: root.columns, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 };
            if (event.key === Qt.Key_Escape)
                Switcher.stop();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                Switcher.finish();
            else if (event.key in steps)
                Switcher.step(steps[event.key]);
            else
                return;
            event.accepted = true;
        }
    }

    Rectangle {
        id: board

        anchors.centerIn: parent
        width: grid.width + Theme.px(28)
        height: grid.height + Theme.px(28)
        radius: Theme.radius(26)
        color: Theme.panel
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)

        MouseArea {
            anchors.fill: parent
        }

        Grid {
            id: grid

            anchors.centerIn: parent
            columns: root.columns
            spacing: root.gap

            Repeater {
                model: ScriptModel {
                    values: Switcher.windows
                }

                Cut {
                    id: cell

                    required property var modelData
                    required property int index
                    readonly property bool current: index === Switcher.index
                    readonly property string appId: modelData?.wayland?.appId ?? ""
                    readonly property color ink: current ? Theme.ink : Theme.text

                    width: root.cellWidth
                    height: root.cellHeight
                    round: 18
                    tight: 6
                    color: current ? Theme.accent : Theme.tint(0)

                    Row {
                        x: Theme.px(12)
                        height: root.header
                        spacing: Theme.px(8)

                        IconImage {
                            id: appIcon

                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: Theme.px(20)
                            source: Apps.iconOf(cell.appId)
                            visible: source.toString() !== ""
                        }
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !appIcon.visible
                            name: "window"
                            size: 19
                            color: cell.ink
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            width: cell.width - Theme.px(52)
                            text: cell.modelData?.title || Apps.nameOf(cell.appId)
                            size: 14
                            color: cell.ink
                            elide: Text.ElideRight
                        }
                    }

                    Item {
                        id: frame

                        x: Theme.px(8)
                        y: root.header
                        width: parent.width - Theme.px(16)
                        height: parent.height - y - Theme.px(8)

                        ClippingRectangle {
                            anchors.centerIn: parent
                            width: picture.hasContent ? picture.implicitWidth : parent.width
                            height: picture.hasContent ? picture.implicitHeight : parent.height
                            radius: Theme.radius(10)
                            color: Theme.field

                            WindowPicture {
                                id: picture

                                anchors.fill: parent
                                window: cell.modelData
                                active: root.shown
                                constraintSize: Qt.size(frame.width, frame.height)
                            }
                        }
                        // Where it is, when that is not here.
                        Cut {
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: Theme.px(4)
                            visible: cell.modelData?.workspace?.id !== Workspaces.active
                            width: Math.max(height, place.implicitWidth + Theme.px(14))
                            height: Theme.px(24)
                            round: 9
                            tight: 3
                            color: Theme.solid

                            Label {
                                id: place

                                anchors.centerIn: parent
                                text: (cell.modelData?.workspace?.name ?? "").replace("special:", "")
                                size: 13
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: event => {
                            const at = mapToGlobal(event.x, event.y);
                            if (root.rest === null)
                                root.rest = at;
                            if (Math.abs(at.x - root.rest.x) + Math.abs(at.y - root.rest.y) > 3)
                                Switcher.index = cell.index;
                        }
                        onClicked: {
                            Switcher.index = cell.index;
                            Switcher.finish();
                        }
                    }
                }
            }
        }
    }
}
