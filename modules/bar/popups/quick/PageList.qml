import QtQuick
import Quickshell
import qs.config

// A scrolling list that grows with its rows, up to a limit.
Rectangle {
    id: root

    property alias values: model.values
    property alias objectProp: model.objectProp // tells plain objects apart
    property alias delegate: view.delegate
    property real limit: 330

    implicitHeight: Math.min(view.contentHeight, Theme.px(limit)) + Theme.px(8)
    visible: view.count > 0

    // Eases when rows come and go. A row that unfolds has its own animation.
    Behavior on implicitHeight {
        enabled: settling.running
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: settling

        interval: 60
    }

    radius: Theme.radius(18)
    color: Theme.field

    ListView {
        id: view

        anchors.fill: parent
        anchors.margins: Theme.px(4)
        clip: true
        onCountChanged: settling.restart()
        spacing: Theme.px(2)
        boundsBehavior: Flickable.StopAtBounds
        // Rows change height, so keep them all measured.
        cacheBuffer: 4000
        add: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.quick
            }
        }
        displaced: Transition {
            NumberAnimation {
                property: "y"
                duration: Theme.quick
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "opacity"
                to: 1
                duration: Theme.quick
            }
        }
        model: ScriptModel {
            id: model
        }
    }
}
