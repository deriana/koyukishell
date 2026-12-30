import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

BarPopup {
    id: root

    readonly property var tiles: [
        { name: "Wi-Fi", icon: "wifi", on: Network.wifiOn, state: Network.wifiName || (Network.wifiOn ? "Not connected" : "Off"), flip: () => Network.setWifi(!Network.wifiOn) },
        { name: "Bluetooth", icon: "bluetooth", on: Network.bluetoothOn, state: Network.bluetoothName || (Network.bluetoothOn ? "On" : "Off"), flip: () => Network.setBluetooth(!Network.bluetoothOn) },
        { name: "Quiet mode", icon: "bell", slashed: true, on: Config.notifications.quiet, state: Config.notifications.quiet ? "On" : "Off", flip: () => {
                Config.notifications.quiet = !Config.notifications.quiet;
                Config.save();
            } },
        { name: "Night light", icon: "moon", on: NightLight.on, missing: !NightLight.installed, state: !NightLight.installed ? "Not installed" : NightLight.on ? "On" : "Off", flip: () => NightLight.toggle() },
        { name: "Dark mode", icon: "contrast", on: Config.theme.dark, state: Config.theme.dark ? "On" : "Off", flip: () => {
                Config.theme.dark = !Config.theme.dark;
                Config.save();
            } },
        { name: "Airplane", icon: "plane", on: Network.airplane, state: Network.airplane ? "On" : "Off", flip: () => Network.setAirplane(!Network.airplane) }
    ]

    align: "end"
    cardWidth: 364
    padding: 10

    onShownChanged: if (shown)
        Brightness.refresh()

    ColumnLayout {
        width: parent.width
        spacing: 0

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            uniformCellWidths: true
            rowSpacing: Theme.px(8)
            columnSpacing: Theme.px(8)

            Repeater {
                // A count keeps the tiles alive when their state changes.
                model: root.tiles.length

                Cut {
                    id: tile

                    required property int index
                    readonly property var info: root.tiles[index]
                    readonly property color ink: info.on ? Theme.ink : Theme.text

                    Layout.fillWidth: true
                    implicitHeight: Theme.px(62)
                    round: 18
                    tight: 6
                    opacity: info.missing ? 0.5 : 1
                    color: info.on ? (area.containsMouse ? Qt.tint(Theme.accent, Theme.tint(0.16)) : Theme.accent) : Theme.tint(area.containsMouse ? 0.17 : 0.1)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.quick
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.px(12)
                        anchors.rightMargin: Theme.px(12)
                        spacing: Theme.px(12)

                        Icon {
                            name: tile.info.icon
                            slashed: tile.info.slashed ?? false
                            size: 22
                            weight: 2
                            color: tile.ink
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Label {
                                Layout.fillWidth: true
                                text: tile.info.name
                                size: 16
                                color: tile.ink
                                elide: Text.ElideRight
                            }
                            Label {
                                Layout.fillWidth: true
                                text: tile.info.state
                                size: 14
                                color: tile.info.on ? Theme.ink2 : Theme.text
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        enabled: !tile.info.missing
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tile.info.flip()
                    }
                }
            }
        }

        VolumeRow {
            Layout.fillWidth: true
            Layout.topMargin: Theme.px(8)
            Layout.preferredHeight: Theme.px(40)
            Layout.rightMargin: Theme.px(8)
        }

        RowLayout {
            visible: Brightness.available
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(40)
            Layout.rightMargin: Theme.px(8)
            spacing: Theme.px(10)

            Item {
                implicitWidth: Theme.px(38)
                implicitHeight: Theme.px(38)

                Icon {
                    anchors.centerIn: parent
                    name: "sun"
                    size: 21
                    weight: 2
                }
            }
            SliderBar {
                Layout.fillWidth: true
                // The screen never goes below 10%, so the track starts there.
                value: (Brightness.percent - 10) / 90
                onMoved: value => Brightness.set(Math.round(10 + value * 90))
            }
            Label {
                Layout.preferredWidth: Theme.px(30)
                horizontalAlignment: Text.AlignRight
                text: Brightness.percent
            }
        }
    }
}
