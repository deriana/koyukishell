import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.config
import qs.components
import qs.services

BarPopup {
    id: root

    gap: vertical ? 12 : 13 // measured from the button, not the pill
    cardWidth: 304
    padding: 10

    onShownChanged: if (shown)
        Audio.refreshPorts()

    ColumnLayout {
        width: parent.width
        spacing: Theme.px(6)

        VolumeRow {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(44)
            Layout.rightMargin: Theme.px(8)
        }

        // Two outputs sit side by side as in the design; more go in a list.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: outputs.implicitHeight + Theme.px(6)
            radius: Theme.radius(16)
            color: Theme.field

            GridLayout {
                id: outputs

                anchors.fill: parent
                anchors.margins: Theme.px(3)
                columns: Audio.sinks.length === 2 ? 2 : 1
                uniformCellWidths: true
                rowSpacing: 0
                columnSpacing: 0

                Repeater {
                    model: Audio.sinks

                    Cut {
                        id: output

                        required property PwNode modelData
                        readonly property bool current: modelData === Audio.sink

                        Layout.fillWidth: true
                        implicitHeight: Theme.px(36)
                        round: 13
                        tight: 4
                        color: current ? Theme.accent : area.containsMouse ? Theme.tint(0.1) : "transparent"

                        Label {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.px(10)
                            anchors.rightMargin: Theme.px(10)
                            horizontalAlignment: Text.AlignHCenter
                            text: Audio.shortName(output.modelData)
                            color: output.current ? Theme.ink : Theme.text
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: area

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Audio.use(output.modelData)
                        }
                    }
                }
            }
        }
    }
}
