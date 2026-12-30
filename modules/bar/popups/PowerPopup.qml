import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

BarPopup {
    id: root

    property int asking: -1 // the row waiting for a second click
    readonly property var actions: [
        { name: "Lock", icon: "lock", run: () => Session.lock() },
        { name: "Sleep", icon: "moon", run: () => Session.sleep() },
        { name: "Log out", icon: "logout", confirm: true, run: () => Session.logOut() },
        { name: "Restart", icon: "restart", confirm: true, run: () => Session.restart() },
        { name: "Shut down", icon: "shutdown", confirm: true, run: () => Session.shutDown() }
    ]

    signal done

    align: "end"
    cardWidth: 256
    padding: 8

    onShownChanged: asking = -1

    ColumnLayout {
        width: parent.width
        spacing: Theme.px(2)

        Repeater {
            model: root.actions

            Cut {
                id: row

                required property var modelData
                required property int index
                readonly property bool ask: root.asking === index
                readonly property bool last: index === root.actions.length - 1
                readonly property color ink: ask ? Theme.ink : last ? Theme.alert : Theme.text

                Layout.fillWidth: true
                implicitHeight: Theme.px(46)
                round: 17
                tight: 6
                color: ask ? Theme.alert : !area.containsMouse ? "transparent" : last ? Qt.alpha(Theme.alert, 0.14) : Theme.tint(0.1)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.px(12)
                    anchors.rightMargin: Theme.px(14)
                    spacing: Theme.px(13)

                    Icon {
                        name: row.modelData.icon
                        size: 21
                        weight: 2
                        color: row.ink
                    }
                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.name + (row.ask ? "?" : "")
                        size: 16
                        color: row.ink
                    }
                    Label {
                        visible: row.ask
                        text: "Confirm"
                        size: 14
                        color: row.ink
                    }
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (row.modelData.confirm && !row.ask) {
                            root.asking = row.index;
                        } else {
                            row.modelData.run();
                            root.done();
                        }
                    }
                }
            }
        }
    }
}
