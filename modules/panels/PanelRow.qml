import QtQuick
import qs.config
import qs.components

// A row in a SearchPanel.
Item {
    id: root

    readonly property ListView view: ListView.view
    readonly property bool current: ListView.isCurrentItem
    readonly property color ink: current ? Theme.ink : Theme.text
    readonly property color subInk: current ? Theme.ink2 : Theme.sub
    readonly property color tile: current ? Theme.solid : Theme.tint(0.12)
    default property alias content: inner.data

    signal clicked

    width: view?.width ?? 0
    height: Theme.px(56)

    HoverHandler {
        id: hover

        // Scrolling under a still pointer is not pointing.
        property point last: Qt.point(-1, -1)

        onPointChanged: {
            const at = point.scenePosition;
            if (hovered && last.x >= 0 && (at.x !== last.x || at.y !== last.y))
                root.view.pointing = true;
            last = hovered ? at : Qt.point(-1, -1);
        }
    }

    Cut {
        anchors.fill: parent
        round: 18
        tight: 6
        color: root.current ? Theme.accent : Theme.tint(hover.hovered && (root.view?.pointing ?? false) ? 0.07 : 0)
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Item {
        id: inner

        anchors.fill: parent
    }
}
