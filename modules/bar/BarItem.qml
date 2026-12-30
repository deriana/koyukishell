import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// An icon and value inside a pill. Buttons light up under the pointer.
Item {
    id: root

    required property bool vertical
    property bool button: false
    property bool active: false // its popup is open
    property real gap: 5
    property real pad: button ? 7 : 0
    default property alias content: grid.data

    signal clicked
    signal menuAsked // the right button
    signal scrolled(int step)

    Layout.alignment: Qt.AlignCenter
    // The highlight reaches past the content without pushing its neighbours away.
    Layout.leftMargin: vertical ? 0 : -Theme.px(pad)
    Layout.rightMargin: Layout.leftMargin
    implicitWidth: vertical ? Theme.px(32) : grid.implicitWidth + Theme.px(pad) * 2
    implicitHeight: vertical ? grid.implicitHeight + Theme.px(8) : Theme.px(22)

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius(11)
        color: Theme.tint(0.16)
        opacity: root.active || root.button && mouse.containsMouse ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.quick
            }
        }
    }

    GridLayout {
        id: grid

        anchors.centerIn: parent
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        rowSpacing: Theme.px(root.gap)
        columnSpacing: Theme.px(root.gap)
    }

    MouseArea {
        id: mouse

        property int travel: 0

        anchors.fill: parent
        enabled: root.button
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? root.menuAsked() : root.clicked()
        onWheel: wheel => {
            if (Touch.lifted(wheel.angleDelta))
                return;
            // Touchpads send many small steps; a mouse notch is 120.
            travel += wheel.angleDelta.y;
            const steps = Math.trunc(travel / 120);
            if (steps !== 0) {
                travel -= steps * 120;
                root.scrolled(steps);
            }
        }
    }
}
