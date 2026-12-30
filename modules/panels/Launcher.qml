import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

SearchPanel {
    id: root

    name: "launcher"
    placeholder: "Search apps"
    emptyText: "No matching apps"
    results: Apps.search(query)
    onPicked: app => {
        Panels.close();
        Apps.launch(app);
    }

    delegate: PanelRow {
        id: row

        required property DesktopEntry modelData

        onClicked: root.picked(modelData)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(8)
            anchors.rightMargin: Theme.px(14)
            spacing: Theme.px(14)

            Cut {
                implicitWidth: Theme.px(40)
                implicitHeight: Theme.px(40)
                round: 13
                tight: 4
                color: row.tile

                IconImage {
                    id: appIcon

                    anchors.centerIn: parent
                    implicitSize: Theme.px(26)
                    source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) : ""
                    visible: source.toString() !== ""
                    asynchronous: true
                }
                Icon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible
                    name: "window"
                    size: 22
                }
            }
            Label {
                Layout.fillWidth: true
                text: row.modelData.name
                size: 17
                color: row.ink
                elide: Text.ElideRight
            }
            Label {
                Layout.maximumWidth: Theme.px(170)
                text: Apps.kind(row.modelData)
                size: 14
                color: row.subInk
                elide: Text.ElideRight
            }
        }
    }
}
