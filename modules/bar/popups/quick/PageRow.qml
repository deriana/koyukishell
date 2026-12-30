import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// A list row that unfolds to show its actions.
Cut {
    id: root

    property string icon: ""
    property int bars: 3
    property string title: ""
    property string note: ""
    property string error: ""
    property bool current: false
    property bool open: false
    property bool secured: false
    default property alias actions: drawer.data
    readonly property color ink: current && !open ? Theme.ink : Theme.text

    signal clicked

    width: ListView.view?.width ?? 0
    implicitHeight: body.implicitHeight
    round: 14
    tight: 5
    color: open ? Theme.tint(0.08) : current ? Theme.accent : area.containsMouse ? Theme.tint(0.1) : Theme.tint(0)
    clip: true

    Behavior on color {
        ColorAnimation {
            duration: Theme.hover
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    ColumnLayout {
        id: body

        width: parent.width
        spacing: 0

        Item {
            Layout.fillWidth: true
            implicitHeight: Theme.px(50)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.px(12)
                anchors.rightMargin: Theme.px(12)
                spacing: Theme.px(12)

                Icon {
                    name: root.icon
                    bars: root.bars
                    size: 20
                    weight: 2
                    color: root.current && root.open ? Theme.accent : root.ink
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Label {
                        Layout.fillWidth: true
                        text: root.title
                        color: root.ink
                        elide: Text.ElideRight
                    }
                    Label {
                        visible: text !== ""
                        Layout.fillWidth: true
                        text: root.error || root.note
                        size: 14
                        color: root.error ? Theme.alert : root.current && !root.open ? Theme.ink2 : Theme.sub
                        elide: Text.ElideRight
                    }
                }
                Icon {
                    visible: root.secured
                    name: "lock"
                    size: 16
                    color: root.current && !root.open ? Theme.ink : Theme.dim
                }
            }
            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clicked()
            }
        }

        ColumnLayout {
            id: drawer

            visible: root.open
            opacity: root.open ? 1 : 0
            Layout.fillWidth: true
            Layout.margins: Theme.px(8)
            Layout.topMargin: 0
            spacing: Theme.px(8)

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.quick
                }
            }
        }
    }
}
