import QtQuick
import QtQuick.Layouts
import qs.config

// One of the three rounded groups that make up the bar.
Rectangle {
    id: root

    required property bool vertical
    property real gap: 14
    property real inset: 16
    readonly property bool bare: Config.bar.style === "full" // the bar itself is the strip
    default property alias content: grid.data
    property alias under: below.data // behind the content, and measured from its corner

    implicitWidth: vertical ? Theme.px(38) : grid.implicitWidth + Theme.px(inset) * 2
    implicitHeight: vertical ? grid.implicitHeight + Theme.px(10) * 2 : Theme.px(30)
    radius: Theme.radius(vertical ? 19 : 15)
    color: bare ? "transparent" : Theme.bar
    border.width: Theme.dark || bare ? 0 : 1
    border.color: Theme.tint(0.16)

    Item {
        id: below

        anchors.fill: grid
    }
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
