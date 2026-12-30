import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.modules.bar.popups.quick

BarPopup {
    id: root

    property string page: "" // "", wifi, bluetooth, vpn, hotspot or sound
    readonly property var tiles: [
        { name: "Wi-Fi", page: "wifi", icon: "wifi", on: Connectivity.wifiOn, state: Connectivity.wifiName || (Connectivity.wifiOn ? "Not connected" : "Off"), flip: () => Connectivity.setWifi(!Connectivity.wifiOn) },
        { name: "Bluetooth", page: "bluetooth", icon: "bluetooth", on: Connectivity.bluetoothOn, state: Connectivity.bluetoothName || (Connectivity.bluetoothOn ? "On" : "Off"), flip: () => Connectivity.setBluetooth(!Connectivity.bluetoothOn) },
        { name: "VPN", page: "vpn", icon: "shield", on: Vpn.active !== null, state: Vpn.busy ? "One moment…" : Vpn.active?.name ?? (Vpn.all.length > 0 ? "Off" : "None yet"), flip: () => Vpn.all.length > 0 ? Vpn.toggle() : root.page = "vpn" },
        // Starting one ends the Wi-Fi connection, so that is only done on its page.
        { name: "Hotspot", page: "hotspot", icon: "hotspot", on: Hotspot.on, missing: !Hotspot.possible, state: Hotspot.on ? Hotspot.ssid : "Off", flip: () => root.page = "hotspot" },
        { name: "Quiet mode", icon: "bell", slashed: true, on: Config.notifications.quiet, state: Config.notifications.quiet ? "On" : "Off", flip: () => {
                Config.notifications.quiet = !Config.notifications.quiet;
                Config.save();
            } },
        { name: "Night light", icon: "moon", on: NightLight.on, missing: !NightLight.installed, state: !NightLight.installed ? "Not installed" : NightLight.on ? "On" : "Off", flip: () => NightLight.toggle() },
        { name: "Dark mode", icon: "contrast", on: Config.theme.dark, state: Config.theme.dark ? "On" : "Off", flip: () => {
                Config.theme.dark = !Config.theme.dark;
                Config.save();
            } },
        { name: "Airplane", icon: "plane", on: Connectivity.airplane, state: Connectivity.airplane ? "On" : "Off", flip: () => Connectivity.setAirplane(!Connectivity.airplane) },
        { name: "Caffeine", icon: "coffee", on: Idle.awake, state: Idle.awake ? "On until you turn it off" : "Off", flip: () => Idle.awake = !Idle.awake }
    ]

    align: "end"
    cardWidth: 364
    padding: 10

    reserve: 700

    signal done

    Binding {
        target: Vpn
        property: "watching"
        value: root.shown
    }
    Binding {
        target: Hotspot
        property: "watching"
        value: root.shown
    }
    onShownChanged: if (shown) {
        Brightness.refresh();
        Profile.refresh();
        NightLight.check();
    }
    // Not before it has faded out, or the first page would flash by.
    onVisibleChanged: if (!visible)
        page = ""

    // One page of the popup. Lists slide in from the right, the first page from the left.
    component Turn: Item {
        id: turn

        property string name: ""
        property bool current: root.page === name
        default property Item page

        data: [page]
        width: parent.width
        height: page.implicitHeight
        enabled: current
        visible: opacity > 0
        opacity: 0
        x: Theme.px(name ? 28 : -28)

        // Fades as one picture, and the old page is gone before the new one shows.
        layer.enabled: opacity < 1

        states: State {
            name: "current"
            when: turn.current

            PropertyChanges {
                turn.opacity: 1
                turn.x: 0
            }
        }
        transitions: [
            Transition {
                to: "current"
                enabled: root.visible

                SequentialAnimation {
                    PauseAnimation {
                        duration: 80
                    }
                    ParallelAnimation {
                        NumberAnimation {
                            property: "opacity"
                            duration: Theme.quick
                        }
                        NumberAnimation {
                            property: "x"
                            duration: Theme.quick + 60
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            },
            Transition {
                from: "current"
                enabled: root.visible

                NumberAnimation {
                    properties: "opacity,x"
                    duration: 80
                }
            }
        ]
    }

    // As tall as the page that is showing, easing over when the page turns.
    Item {
        id: pages

        readonly property string page: root.page

        onPageChanged: turning.restart()
        clip: true

        Behavior on height {
            enabled: turning.running && root.visible
            NumberAnimation {
                duration: Theme.quick + 60
                easing.type: Easing.OutCubic
            }
        }

        Timer {
            id: turning

            interval: 60
        }

        width: parent.width
        // Never shorter than the first page, so it does not dip while a list fills.
        height: Math.max(main.implicitHeight, (({ wifi: wifi, bluetooth: bluetooth, vpn: vpn, hotspot: hotspot, sound: sound })[root.page] ?? main).implicitHeight)

        Turn {
            name: "wifi"

            WifiPage {
                id: wifi

                shown: parent.visible && root.visible
                width: parent.width
                onBack: root.page = ""
            }
        }
        Turn {
            name: "bluetooth"

            BluetoothPage {
                id: bluetooth

                shown: parent.visible && root.visible
                width: parent.width
                onBack: root.page = ""
            }
        }
        Turn {
            name: "vpn"

            VpnPage {
                id: vpn

                shown: parent.visible && root.visible
                width: parent.width
                onBack: root.page = ""
                onLeave: root.done()
            }
        }
        Turn {
            name: "hotspot"

            HotspotPage {
                id: hotspot

                shown: parent.visible && root.visible
                width: parent.width
                onBack: root.page = ""
            }
        }
        Turn {
            name: "sound"

            SoundPage {
                id: sound

                shown: parent.visible && root.visible
                width: parent.width
                onBack: root.page = ""
            }
        }

        Turn {
            ColumnLayout {
                id: main

                width: parent.width
                spacing: 0

                ProfileCard {
                    visible: Config.profile.card
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.px(8)
                    shown: root.shown
                    pointed: over.containsMouse

                    MouseArea {
                        id: over

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.done();
                            Settings.show("Profile");
                        }
                    }
                }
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
                        readonly property bool lit: area.containsMouse && !arrow.containsMouse

                            Layout.fillWidth: true
                            // An odd one at the end takes the whole row.
                            Layout.columnSpan: index === root.tiles.length - 1 && index % 2 === 0 ? 2 : 1
                            implicitHeight: Theme.px(62)
                            round: 18
                            tight: 6
                            opacity: info.missing ? 0.5 : 1
                            color: info.on ? (tile.lit ? Qt.tint(Theme.accent, Theme.tint(0.16)) : Theme.accent) : Theme.tint(tile.lit ? 0.17 : 0.1)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.quick
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.px(12)
                                anchors.rightMargin: Theme.px(tile.info.page ? 34 : 12)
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

                            // The arrow opens the list; the rest of the tile is the switch. It takes
                            // clicks well past its edge, since a miss would turn the radio off.
                            MouseArea {
                                id: arrow

                                visible: tile.info.page !== undefined
                                anchors.right: parent.right
                                width: Theme.px(46)
                                height: parent.height
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.page = tile.info.page

                                Cut {
                                    anchors.right: parent.right
                                    anchors.rightMargin: Theme.px(6)
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.px(28)
                                    height: Theme.px(36)
                                    round: 11
                                    tight: 4
                                    color: Qt.alpha(tile.ink, arrow.pressed ? 0.28 : arrow.containsMouse ? 0.18 : 0)

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.hover
                                        }
                                    }

                                    Icon {
                                        anchors.centerIn: parent
                                        anchors.horizontalCenterOffset: arrow.containsMouse ? Theme.px(2) : 0
                                        name: "right"
                                        size: 18
                                        weight: 2.2
                                        color: tile.ink

                                        Behavior on anchors.horizontalCenterOffset {
                                            NumberAnimation {
                                                duration: Theme.hover
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }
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
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(40)
                    spacing: 0

                    BrightnessRow {
                        opacity: Brightness.available ? 1 : 0
                        enabled: Brightness.available
                        Layout.fillWidth: true
                    }
                    IconButton {
                        icon: "sliders"
                        iconSize: 18
                        side: 34
                        onClicked: {
                            root.done();
                            Settings.show();
                        }
                    }
                }
            }
        }
    }
}
