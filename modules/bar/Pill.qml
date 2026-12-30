import QtQuick
import QtQuick.Layouts
import qs.config

// One of the three rounded groups that make up the bar.
Rectangle {
    id: root

    required property bool vertical
    property real gap: 14
    property real inset: 16
    default property alias content: grid.data

    implicitWidth: vertical ? Theme.px(38) : grid.implicitWidth + Theme.px(inset) * 2
    implicitHeight: vertical ? grid.implicitHeight + Theme.px(10) * 2 : Theme.px(30)
    radius: Theme.radius(vertical ? 19 : 15)
    color: Theme.solid
    border.width: Theme.dark ? 0 : 1
    border.color: Theme.tint(0.16)

    GridLayout {
        id: grid

        anchors.centerIn: parent
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        rowSpacing: Theme.px(root.vertical ? Math.min(root.gap, 8) : 0)
        columnSpacing: Theme.px(root.gap)
    }
}
