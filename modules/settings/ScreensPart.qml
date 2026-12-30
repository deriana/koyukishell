import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Scale and resolution of each screen, and with more than one, how they stand together.
ColumnLayout {
    id: root

    readonly property list<var> all: Desktop.screens
    readonly property bool many: all.length > 1
    property string picked: ""
    readonly property string chosen: (all.find(s => s.name === picked) ?? all.find(s => !s.off) ?? all[0])?.name ?? ""
    readonly property list<var> on: all.filter(s => !s.off)
    readonly property string way: on.some(s => s.mirror) ? "mirror" : on.length === 1 ? on[0].name : on.length === all.length ? "extend" : ""

    function use(way: string): void {
        const wants = {};
        for (const s of all)
            wants[s.name] = { off: way !== "extend" && way !== "mirror" && way !== s.name, mirror: way === "mirror" && s.number > 1 };
        Desktop.tryScreens(wants);
    }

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

    Segments {
        visible: root.many
        Layout.bottomMargin: Theme.px(6)
        options: [
            { id: "extend", name: "Extend" },
            { id: "mirror", name: "Mirror" },
            ...root.all.map(s => ({ id: s.name, name: root.all.length === 2 && root.all[0].builtIn && !root.all[1].builtIn ? (s.builtIn ? "Only built-in" : "Only external") : `Only ${s.number}` }))
        ]
        current: root.way
        onPicked: id => {
            if (id !== root.way)
                root.use(id);
        }
    }
    ScreenMap {
        visible: root.many
        Layout.fillWidth: true
        chosen: root.chosen
        onPicked: name => root.picked = name
    }
    Label {
        visible: root.many && root.way !== "mirror" && root.on.length > 1
        Layout.bottomMargin: Theme.px(10)
        text: "Drag a screen to where it stands on your desk."
        size: 14
        color: Theme.sub
    }

    Label {
        visible: !root.many
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.px(8)
        text: "Connect another screen to extend or mirror this one, and to arrange them."
        size: 14
        color: Theme.sub
        wrapMode: Text.Wrap
    }

    Repeater {
        model: ScriptModel {
            values: root.many ? root.all.filter(s => s.name === root.chosen) : root.all
            objectProp: "name"
        }

        ColumnLayout {
            id: screen

            required property var modelData
            readonly property bool standing: !modelData.off && !modelData.mirror
            // Those that leave whole pixels, which are the sharpest.
            readonly property list<var> scales: {
                const fits = [60, 80, 90, 100, 120, 150, 160, 180, 200, 240, 300, 360].filter(k => modelData.width * 120 % k === 0 && modelData.height * 120 % k === 0).map(k => k / 120);
                return fits.map(s => [s.toFixed(2), `${Math.round(s * 100)}%`]);
            }

            function change(what: var): void {
                Desktop.tryScreens({ [modelData.name]: what });
            }

            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                text: (root.many ? `${screen.modelData.number}  ` : "") + screen.modelData.about
                size: 18
                elide: Text.ElideRight
            }
            Label {
                Layout.bottomMargin: Theme.px(6)
                text: screen.modelData.off ? "Turned off" : screen.modelData.mirror ? "Shows the same as another screen" : `${screen.modelData.width} × ${screen.modelData.height} at ${screen.modelData.rate} Hz`
                color: Theme.sub
            }
            SettingRow {
                visible: root.all.length > 2
                modelData: ({
                        kind: "flip",
                        label: "Use this screen",
                        needs: () => screen.modelData.off || root.on.length > 1,
                        get: () => !screen.modelData.off,
                        set: v => screen.change({ off: !v, mirror: false })
                    })
            }
            SettingRow {
                visible: screen.standing
                modelData: ({
                        kind: "drop",
                        label: "Screen scale",
                        get: () => screen.modelData.scale.toFixed(2),
                        set: v => screen.change({ scale: Number(v) }),
                        options: () => screen.scales,
                        own: { min: 50, max: 300, get: () => Math.round(screen.modelData.scale * 100), set: v => screen.change({ scale: v / 100 }) }
                    })
            }
            SettingRow {
                visible: screen.standing && screen.modelData.modes.length > 1
                modelData: ({
                        kind: "drop",
                        label: "Resolution",
                        get: () => screen.modelData.mode,
                        set: v => screen.change({ mode: v }),
                        options: () => screen.modelData.modes.map(m => [m, m.replace("x", " × ").replace("@", " at ").replace(/\.\d+$/, " Hz")])
                    })
            }
            SettingRow {
                visible: screen.standing && root.many
                modelData: ({
                        kind: "drop",
                        label: "Turned",
                        get: () => screen.modelData.turn,
                        set: v => screen.change({ turn: v }),
                        options: () => [[0, "Not turned"], [1, "90°"], [2, "180°"], [3, "270°"]]
                    })
            }
        }
    }
}
