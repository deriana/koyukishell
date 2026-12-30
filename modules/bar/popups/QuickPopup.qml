import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.modules.bar.popups.quick

BarPopup {
    id: root

    property string page: "" // "", wifi, bluetooth or sound
    readonly property var tiles: [
        { name: "Wi-Fi", page: "wifi", icon: "wifi", on: Connectivity.wifiOn, state: Connectivity.wifiName || (Connectivity.wifiOn ? "Not connected" : "Off"), flip: () => Connectivity.setWifi(!Connectivity.wifiOn) },
        { name: "Bluetooth", page: "bluetooth", icon: "bluetooth", on: Connectivity.bluetoothOn, state: Connectivity.bluetoothName || (Connectivity.bluetoothOn ? "On" : "Off"), flip: () => Connectivity.setBluetooth(!Connectivity.bluetoothOn) },
        { name: "Quiet mode", icon: "bell", slashed: true, on: Config.notifications.quiet, state: Config.notifications.quiet ? "On" : "Off", flip: () => {
                Config.notifications.quiet = !Config.notifications.quiet;
                Config.save();
            } },
        { name: "Night light", icon: "moon", on: NightLight.on, missing: !NightLight.installed, state: !NightLight.installed ? "Not installed" : NightLight.on ? "On" : "Off", flip: () => NightLight.toggle() },
        { name: "Dark mode", icon: "contrast", on: Config.theme.dark, state: Config.theme.dark ? "On" : "Off", flip: () => {
                Config.theme.dark = !Config.theme.dark;
                Config.save();
            } },
        { name: "Airplane", icon: "plane", on: Connectivity.airplane, state: Connectivity.airplane ? "On" : "Off", flip: () => Connectivity.setAirplane(!Connectivity.airplane) }
    ]

    align: "end"
    cardWidth: 364
    padding: 10

    onShownChanged: {
        if (shown)
            Brightness.refresh();
        else
            page = "";
    }

    // As tall as the page that is showing.
    Item {
        width: parent.width
        height: (({ wifi: wifi, bluetooth: bluetooth, sound: sound })[root.page] ?? main).implicitHeight

        WifiPage {
            id: wifi

            visible: root.page === "wifi"
            shown: visible && root.shown
            width: parent.width
            onBack: root.page = ""
        }
        BluetoothPage {
            id: bluetooth

            visible: root.page === "bluetooth"
            shown: visible && root.shown
            width: parent.width
            onBack: root.page = ""
        }
        SoundPage {
            id: sound

            visible: root.page === "sound"
            shown: visible && root.shown
            width: parent.width
            onBack: root.page = ""
        }

        ColumnLayout {
            id: main

            visible: root.page === ""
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
                            anchors.rightMargin: Theme.px(tile.info.page ? 30 : 12)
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

                        // The arrow opens the list; the rest of the tile is the switch.
                        // Its area is wide, since a miss would turn the radio off.
                        Rectangle {
                            visible: tile.info.page !== undefined
                            anchors.right: parent.right
                            width: Theme.px(46)
                            height: parent.height
                            radius: tile.radius
                            color: arrow.containsMouse ? Qt.alpha(tile.ink, 0.14) : "transparent"

                            Icon {
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.px(8)
                                anchors.verticalCenter: parent.verticalCenter
                                name: "right"
                                size: 18
                                weight: 2.2
                                color: tile.ink
                            }
                            MouseArea {
                                id: arrow

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.page = tile.info.page
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.px(8)
                Layout.preferredHeight: Theme.px(40)
                spacing: 0

                VolumeRow {
                    Layout.fillWidth: true
                }
                IconButton {
                    icon: "right"
                    iconSize: 18
                    side: 34
                    onClicked: root.page = "sound"
                }
            }

            RowLayout {
                visible: Brightness.available
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.px(40)
                Layout.rightMargin: Theme.px(34)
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
}
