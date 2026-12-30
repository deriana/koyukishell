import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services
import qs.modules.bar.popups.quick
import qs.modules.panels

// The bits of a settings page that are more than a line.
Loader {
    id: root

    property string part: ""
    property bool shown: false

    sourceComponent: ({ screens: screens, picture: picture, colours: colours, tiles: tiles, lock: lock, noteApps: noteApps, sound: sound, wifi: wifi, vpn: vpn, hotspot: hotspot, bluetooth: bluetooth, loginApps: loginApps, weather: weather, me: me })[part] ?? null

    // A small picture of the wallpaper with words beside it.
    component Hero: RowLayout {
        id: hero

        property string title: ""
        property string about: ""
        property string action: ""
        property bool blurred: false
        property string shows: Wallpapers.source
        property real wide: 224
        default property alias over: frame.data

        signal acted

        spacing: Theme.px(22)

        ClippingRectangle {
            id: frame

            implicitWidth: Theme.px(hero.wide)
            implicitHeight: Theme.px(126)
            radius: Theme.radius(18)
            bottomLeftRadius: Theme.radius(6)
            color: Theme.base

            Image {
                id: small

                anchors.fill: parent
                source: hero.shows
                sourceSize.width: 600
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: !hero.blurred
            }
            MultiEffect {
                anchors.fill: small
                source: small
                visible: hero.blurred
                blurEnabled: true
                blur: 0.5
                blurMax: 24
                autoPaddingEnabled: false
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.px(4)

            Label {
                Layout.fillWidth: true
                text: hero.title
                size: 18
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: hero.about
                color: Theme.sub
                elide: Text.ElideRight
            }
            TextButton {
                Layout.topMargin: Theme.px(8)
                visible: hero.action !== ""
                text: hero.action
                primary: true
                onClicked: hero.acted()
            }
        }
    }

    Component {
        id: screens

        ColumnLayout {
            spacing: Theme.px(4)
            Component.onCompleted: Desktop.refresh()

            RowLayout {
                visible: Desktop.trial !== null
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.px(6)
                spacing: Theme.px(8)

                Label {
                    Layout.fillWidth: true
                    text: `Keep it like this? Goes back in ${Desktop.left} s`
                    color: Theme.accent
                }
                TextButton {
                    text: "Go back"
                    onClicked: Desktop.undoScreen()
                }
                TextButton {
                    text: "Keep"
                    primary: true
                    onClicked: Desktop.keepScreen()
                }
            }

            Repeater {
                model: ScriptModel {
                    values: Desktop.screens
                    objectProp: "name"
                }

                ColumnLayout {
                    id: screen

                    required property var modelData
                    // Those that leave whole pixels, which are the sharpest.
                    readonly property list<var> scales: {
                        const fits = [60, 80, 90, 100, 120, 150, 160, 180, 200, 240, 300, 360].filter(k => modelData.width * 120 % k === 0 && modelData.height * 120 % k === 0).map(k => k / 120);
                        return fits.map(s => [s.toFixed(2), `${Math.round(s * 100)}%`]);
                    }

                    Layout.fillWidth: true
                    spacing: 0

                    Label {
                        text: screen.modelData.about || screen.modelData.name
                        size: 18
                    }
                    Label {
                        Layout.bottomMargin: Theme.px(6)
                        text: `${screen.modelData.width} × ${screen.modelData.height} at ${screen.modelData.rate} Hz`
                        color: Theme.sub
                    }
                    SettingRow {
                        modelData: ({
                                kind: "drop",
                                label: "Screen scale",
                                get: () => screen.modelData.scale.toFixed(2),
                                set: v => Desktop.tryScreen(screen.modelData.name, screen.modelData.mode, Number(v)),
                                options: () => screen.scales,
                                own: { min: 50, max: 300, get: () => Math.round(screen.modelData.scale * 100), set: v => Desktop.tryScreen(screen.modelData.name, screen.modelData.mode, v / 100) }
                            })
                    }
                    SettingRow {
                        visible: screen.modelData.modes.length > 1
                        modelData: ({
                                kind: "drop",
                                label: "Resolution",
                                get: () => screen.modelData.mode,
                                set: v => Desktop.tryScreen(screen.modelData.name, v, screen.modelData.scale),
                                options: () => screen.modelData.modes.map(m => [m, m.replace("x", " × ").replace("@", " at ").replace(/\.\d+$/, " Hz")])
                            })
                    }
                }
            }
        }
    }

    Component {
        id: picture

        Hero {
            title: Wallpapers.all.find(w => w.id === Wallpapers.current)?.name ?? "Wallpaper"
            about: Theme.choice === "Matched" ? "Colours from the wallpaper" : `${Theme.choice} colours`
            action: "Change"
            onActed: Panels.show("wallpaper")
        }
    }

    Component {
        id: colours

        ColourRow {}
    }

    Component {
        id: tiles

        ClippingRectangle {
            id: view

            // A screen 1920 wide, drawn small.
            readonly property real ratio: width / 1920
            readonly property real outer: (Desktop.option("general.gaps_out") ?? 10) * ratio * 2
            readonly property real inner: (Desktop.option("general.gaps_in") ?? 5) * ratio * 2
            // Parts of the screen: x, y, width, height. The first has the focus.
            readonly property var shapes: ({
                    dwindle: [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.25, 0.5], [0.75, 0.5, 0.25, 0.5]],
                    master: [[0, 0, 0.55, 1], [0.55, 0, 0.45, 0.34], [0.55, 0.34, 0.45, 0.33], [0.55, 0.67, 0.45, 0.33]],
                    floating: [[0.34, 0.3, 0.5, 0.6], [0.1, 0.08, 0.5, 0.6]],
                    scrolling: [[0.25, 0, 0.5, 1], [-0.25, 0, 0.5, 1], [0.75, 0, 0.5, 1], [1.25, 0, 0.5, 1]]
                })

            implicitHeight: Theme.px(142)
            radius: Theme.radius(16)
            bottomLeftRadius: Theme.radius(5)
            color: Theme.base

            Image {
                anchors.fill: parent
                source: Wallpapers.source
                sourceSize.width: 900
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Repeater {
                model: view.shapes[Config.hyprland.floating ? "floating" : Desktop.option("general.layout")] ?? view.shapes.dwindle

                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property real w: view.width - view.outer * 2 + view.inner * 2
                    readonly property real h: view.height - view.outer * 2 + view.inner * 2

                    z: index === 0 ? 1 : 0
                    x: view.outer + modelData[0] * w
                    y: view.outer + modelData[1] * h
                    width: Math.max(2, modelData[2] * w - view.inner * 2)
                    height: Math.max(2, modelData[3] * h - view.inner * 2)
                    radius: Theme.radius(22) * 0.35
                    color: Theme.solid
                    border.width: (Desktop.option("general.border_size") ?? 2) * 0.8
                    border.color: index === 0 ? Theme.accent : Theme.edge
                    opacity: index > 0 && Desktop.option("decoration.dim_inactive") ? 1 - (Desktop.option("decoration.dim_strength") ?? 0) : 1

                    Behavior on x {
                        NumberAnimation {
                            duration: Theme.quick
                        }
                    }
                    Behavior on y {
                        NumberAnimation {
                            duration: Theme.quick
                        }
                    }
                }
            }
        }
    }

    Component {
        id: lock

        Hero {
            title: "Preview"
            about: Session.nested ? "Only this window locks" : ""
            action: "Lock now"
            blurred: Config.lock.blur
            shows: Wallpapers.lockSource
            onActed: Lock.lock()

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.shade, 0.34)
            }
            Column {
                readonly property bool middle: Config.lock.place !== "left"

                x: middle ? (parent.width - width) / 2 : parent.width * 0.09
                y: parent.height * (middle ? 0.07 : 0.12)

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    size: ({ small: 14, medium: 19 })[Config.lock.size] ?? 25
                    color: "#ffffff"
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Config.lock.date
                    text: Qt.formatDateTime(clock.date, "dddd d MMMM")
                    size: 6
                    color: "#ffffff"
                }
            }
            SystemClock {
                id: clock

                precision: SystemClock.Minutes
            }
        }
    }

    Component {
        id: noteApps

        ColumnLayout {
            // Those with something in the list, and those switched off.
            readonly property list<string> apps: [...new Set([...Config.notifications.muted, ...Notifications.items.map(n => n.app)])].filter(a => a).sort((a, b) => a.localeCompare(b))

            spacing: 0

            Label {
                visible: parent.apps.length === 0
                Layout.preferredHeight: Theme.px(40)
                text: "Apps show up here once they have sent something"
                size: 14
                color: Theme.sub
            }
            Repeater {
                model: parent.apps

                RowLayout {
                    id: app

                    required property string modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(50)

                    Label {
                        Layout.fillWidth: true
                        text: app.modelData
                        size: 16
                        elide: Text.ElideRight
                    }
                    Toggle {
                        on: !Notifications.isMuted(app.modelData)
                        onFlipped: Notifications.setMuted(app.modelData, on)
                    }
                }
            }
        }
    }

    Component {
        id: sound

        SoundPage {
            headed: false
            shown: root.shown
        }
    }
    Component {
        id: wifi

        WifiPage {
            headed: false
            shown: root.shown
        }
    }
    Component {
        id: vpn

        VpnPage {
            headed: false
            shown: root.shown

            Binding {
                target: Vpn
                property: "watching"
                value: true
                when: root.shown
            }
        }
    }
    Component {
        id: hotspot

        HotspotPage {
            headed: false
            shown: root.shown

            Binding {
                target: Hotspot
                property: "watching"
                value: true
                when: root.shown
            }
        }
    }
    Component {
        id: bluetooth

        BluetoothPage {
            headed: false
            shown: root.shown
        }
    }

    Component {
        id: weather

        WeatherPlace {}
    }
    Component {
        id: loginApps

        LoginApps {}
    }

    Component {
        id: me

        Hero {
            wide: 126
            title: SystemInfo.facts.who ?? ""
            about: SystemInfo.facts.model ?? ""
            Component.onCompleted: {
                SystemInfo.refresh();
                Backup.refresh();
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.shade, 0.4)
            }
            Icon {
                anchors.centerIn: parent
                name: "koyuki"
                size: 72
                color: "#ffffff"
            }
        }
    }
}
