import QtQuick
import Quickshell
import qs.config

// A scrolling list that grows with its rows, up to a limit.
Rectangle {
    id: root

    property alias values: model.values
    property alias delegate: view.delegate
    property real limit: 330

    implicitHeight: Math.min(view.contentHeight, Theme.px(limit)) + Theme.px(8)
    visible: view.count > 0
    radius: Theme.radius(18)
    color: Theme.field

    ListView {
        id: view

        anchors.fill: parent
        anchors.margins: Theme.px(4)
        clip: true
        spacing: Theme.px(2)
        boundsBehavior: Flickable.StopAtBounds
        // Rows change height, so keep them all measured.
        cacheBuffer: 4000
        model: ScriptModel {
            id: model
        }
    }
}
