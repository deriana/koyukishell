import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import qs.modules.bar.popups

PanelWindow {
    id: root

    readonly property string position: ["bottom", "left", "right"].includes(Config.bar.position) ? Config.bar.position : "top"
    readonly property bool vertical: position === "left" || position === "right"
    readonly property int thickness: Theme.px(vertical ? 38 : 30)
    readonly property bool full: Config.bar.style === "full" // one strip along the whole edge
    readonly property int margin: full ? 0 : Theme.px(11)

    property string open: "" // the popup that is showing
    // The popups of plugins, by id. Made when first opened.
    property var extras: ({})

    onOpenChanged: {
        const id = open.startsWith("plugin:") ? open.slice(7) : "", plugin = Plugins.active.find(p => p.id === id);
        if (plugin && !extras[id]) {
            const made = Plugins.make(plugin, "Popup.qml", root, { plugin: Plugins.running[id], position: Qt.binding(() => root.position), target: end.pluginItem(id), shown: Qt.binding(() => root.open === "plugin:" + id) });
            if (made)
                extras = Object.assign({}, extras, { [id]: made });
        }
        Osd.quiet = open === "volume" || open === "quick";
        if (open)
            keys.active = true;
    }

    // Takes a popup name, or a quick settings page: wifi, bluetooth, vpn, hotspot, sound.
    function toggle(name: string): void {
        const page = ["wifi", "bluetooth", "vpn", "hotspot", "sound"].includes(name) ? name : "";
        const popup = page ? "quick" : name;
        const same = open === popup && (popup !== "quick" || quick.page === page);
        open = same ? "" : popup;
        if (!same)
            quick.page = page;
    }

    WlrLayershell.namespace: "koyuki-bar"
    BackgroundEffect.blurRegion: root.full ? strip : pills

    Region {
        id: strip

        item: Theme.frosted ? backing : null
    }
    Region {
        id: pills

        GlassRegion {
            card: start
        }
        GlassRegion {
            card: middle
        }
        GlassRegion {
            card: end
        }
    }
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    implicitWidth: thickness + margin
    implicitHeight: thickness + margin
    exclusiveZone: thickness + margin
    anchors {
        top: root.position !== "bottom"
        bottom: root.position !== "top"
        left: root.position !== "right"
        right: root.position !== "left"
    }

    // Only the pills take clicks; the space between them belongs to what is below.
    mask: Region {
        item: root.full ? backing : start

        Region {
            item: middle
        }
        Region {
            item: end
        }
    }

    Rectangle {
        id: backing

        anchors.fill: parent
        visible: root.full
        color: Theme.bar
    }

    Item {
        id: lane

        x: root.vertical ? (root.position === "left" ? root.margin : 0) : Theme.px(20)
        y: root.vertical ? Theme.px(20) : (root.position === "top" ? root.margin : 0)
        width: root.vertical ? root.thickness : root.width - Theme.px(40)
        height: root.vertical ? root.height - Theme.px(40) : root.thickness

        StartPill {
            id: start

            vertical: root.vertical
        }

        MiddlePill {
            id: middle

            open: root.open
            onToggled: name => root.toggle(name)
            vertical: root.vertical
            room: (root.vertical ? end.y - start.height : end.x - start.width) - Theme.px(16)
            balanced: lane.width - 2 * Math.max(start.width, end.width) - Theme.px(16)
            // In the middle, but it makes way for a long end.
            x: root.vertical ? 0 : Math.round(Math.max(start.width + Theme.px(8), Math.min((lane.width - width) / 2, end.x - width - Theme.px(8))))
            y: root.vertical ? Math.round(Math.max(start.height + Theme.px(8), Math.min((lane.height - height) / 2, end.y - height - Theme.px(8)))) : 0
        }

        EndPill {
            id: end

            room: lane.height - start.height - Theme.px(16 + 116) // and the time
            open: root.open
            onToggled: name => root.toggle(name)
            vertical: root.vertical
            x: root.vertical ? 0 : lane.width - width
            y: root.vertical ? lane.height - height : 0
        }
    }

    WorkspacePopup {
        pill: start
        position: root.position
    }

    Connections {
        target: Settings
        function onOpenChanged(): void {
            if (Settings.open)
                root.open = "";
        }
    }
    Connections {
        target: Plugins
        function onActiveChanged(): void {
            const kept = {};
            for (const [id, popup] of Object.entries(root.extras)) {
                if (Plugins.running[id]) {
                    kept[id] = popup;
                } else {
                    if (root.open === "plugin:" + id)
                        root.open = "";
                    popup.destroy();
                }
            }
            root.extras = kept;
        }
    }

    // A panel takes over the screen, so nothing stays open behind it.
    Connections {
        target: Panels
        function onOpenChanged(): void {
            if (Panels.open)
                root.open = "";
        }
    }

    // A click anywhere else closes the popup.
    HyprlandFocusGrab {
        active: root.open !== ""
        windows: [root, calendar, tray, music, volume, quick, notifications, power, battery, system, ...Object.values(root.extras)]
        onCleared: root.open = ""
    }

    // Made with the first popup and kept: Qt goes on counting one that is gone, and
    // then takes Escape for ambiguous and ignores it.
    Loader {
        id: keys

        active: false

        sourceComponent: Shortcut {
            sequence: "Escape"
            context: Qt.ApplicationShortcut
            enabled: root.open !== ""
            onActivated: {
                if (root.open === "tray" && tray.back())
                    return;
                if (quick.page)
                    quick.page = "";
                else
                    root.open = "";
            }
        }
    }

    CalendarPopup {
        id: calendar

        position: root.position
        target: middle
        shown: root.open === "calendar"
    }

    MusicPopup {
        id: music

        position: root.position
        target: middle
        shown: root.open === "music"
    }

    TrayPopup {
        id: tray

        position: root.position
        target: end
        shown: root.open === "tray"
        onDone: root.open = ""
    }
    Connections {
        target: Tray
        function onItemsChanged(): void {
            if (Tray.items.length === 0 && root.open === "tray")
                root.open = "";
        }
    }

    VolumePopup {
        id: volume

        position: root.position
        target: end.volumeItem
        shown: root.open === "volume"
    }

    QuickPopup {
        id: quick

        position: root.position
        target: end
        shown: root.open === "quick"
        onDone: root.open = ""
    }

    NotificationsPopup {
        id: notifications

        position: root.position
        target: end
        shown: root.open === "notifications"
    }

    PowerPopup {
        id: power

        position: root.position
        target: end
        shown: root.open === "power"
        onDone: root.open = ""
    }

    SystemPopup {
        id: system

        position: root.position
        target: end.systemItem
        shown: root.open === "system"
    }

    BatteryPopup {
        id: battery

        position: root.position
        target: end
        shown: root.open === "battery"
    }
}
