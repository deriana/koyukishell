pragma Singleton

import QtQuick
import Quickshell
import "palette.js" as Palette

// The colours and sizes of the shell.
Singleton {
    id: root

    readonly property var wallpaperPalettes: ({
            "stairs": "Sky",
            "torii-lake": "Moss",
            "sea-at-dusk": "Plum",
            "autumn-field": "Amber"
        })
    readonly property var darkPalettes: ({
            Sky: { solid: "#2a3c4d", field: "#22313f", accent: "#b3bee2", ink: "#263746", ink2: "#33475a", edge: "#596880", text: "#f7e6da", sub: "#ccd6e0", dim: "#a0b1c2", alert: "#ecc3ca", base: "#3f576b" },
            Moss: { solid: "#1d3a33", field: "#162d28", accent: "#a9d8a8", ink: "#17332c", ink2: "#2a4a41", edge: "#4d705b", text: "#f5efd8", sub: "#c5dccf", dim: "#97b8a8", alert: "#f0b3a8", base: "#2f6b5a" },
            Plum: { solid: "#3d2c45", field: "#312338", accent: "#eeb4c4", ink: "#352440", ink2: "#4b3856", edge: "#795a70", text: "#fbeae6", sub: "#dccbdc", dim: "#b8a4bd", alert: "#f3c892", base: "#54405f" },
            Amber: { solid: "#3f2d29", field: "#332420", accent: "#efb57c", ink: "#3a2722", ink2: "#523a33", edge: "#7b5b45", text: "#fbecd9", sub: "#dfcdbd", dim: "#bca597", alert: "#f2a59c", base: "#5b3d36" }
        })
    readonly property var lightPalettes: ({
            Sky: { solid: "#edf4fc", field: "#d8e5f1", accent: "#526198", ink: "#f8fafd", ink2: "#f8fafd", edge: "#b8c2da", text: "#1a2d3f", sub: "#384d60", dim: "#455a6f", alert: "#a8353e", base: "#a5c1dd" },
            Moss: { solid: "#ebf6f3", field: "#d5e8e2", accent: "#2d7430", ink: "#f5fcfa", ink2: "#f5fcfa", edge: "#aacab1", text: "#10322b", sub: "#30524a", dim: "#3e6057", alert: "#a8353e", base: "#9cc9bd" },
            Plum: { solid: "#f7f1fa", field: "#e8dfed", accent: "#984c65", ink: "#fcf9fe", ink2: "#fcf9fe", edge: "#d7b9c7", text: "#33253a", sub: "#53445a", dim: "#615169", alert: "#8c5007", base: "#cab5d5" },
            Amber: { solid: "#fcf1ee", field: "#f1deda", accent: "#8f5400", ink: "#fdf9f8", ink2: "#fdf9f8", edge: "#d7bc9d", text: "#3e231e", sub: "#5f423c", dim: "#6e5049", alert: "#a8353e", base: "#dcb3a9" }
        })

    readonly property bool dark: Config.theme.dark
    readonly property string choice: Config.theme.palette === "Auto" ? wallpaperPalettes[Config.theme.wallpaper] ?? "Matched" : Config.theme.palette
    readonly property var homePalette: paletteFor(choice, dark)

    // The lock screen has the colours of its own picture. It covers everything, so the
    // whole shell simply takes them for as long.
    property bool locked: false // set by Lock
    readonly property string lockPicture: Config.theme.lockWallpaper || Config.theme.wallpaper
    readonly property string lockChoice: Config.theme.palette === "Auto" ? wallpaperPalettes[lockPicture] ?? "Matched" : Config.theme.palette
    readonly property string lockTone: Config.theme.lockWallpaper ? Config.theme.lockTone || Config.theme.tone : Config.theme.tone
    readonly property var lockPalette: paletteFor(lockChoice, dark, lockTone)
    // A picture being looked at but not in use yet: { picture, tone }. Set by the wallpaper panel.
    property var trial: null
    readonly property var trialPalette: trial ? paletteFor(wallpaperPalettes[trial.picture] ?? "Matched", dark, trial.tone) : null
    readonly property var palette: locked ? lockPalette : trialPalette ?? homePalette

    property color solid: palette.solid
    property color field: palette.field
    property color accent: palette.accent
    property color ink: palette.ink
    property color ink2: palette.ink2
    property color edge: palette.edge
    property color text: palette.text
    property color sub: palette.sub
    property color dim: palette.dim
    property color alert: palette.alert
    property color base: palette.base
    // Glass: cards let a little of what is behind them through.
    readonly property real opacity: Math.max(0.8, Math.min(1, Config.theme.opacity))
    readonly property bool frosted: Config.theme.blur && opacity < 1
    readonly property color panel: Qt.alpha(solid, opacity)
    readonly property color bar: Qt.alpha(solid, opacity < 1 ? opacity * 0.96 : 1)
    readonly property color shade: (locked ? paletteFor(lockChoice, true, lockTone) : paletteFor(choice, true)).ink // dims the screen in both modes

    Behavior on solid { Fade {} }
    Behavior on field { Fade {} }
    Behavior on accent { Fade {} }
    Behavior on ink { Fade {} }
    Behavior on ink2 { Fade {} }
    Behavior on edge { Fade {} }
    Behavior on text { Fade {} }
    Behavior on sub { Fade {} }
    Behavior on dim { Fade {} }
    Behavior on alert { Fade {} }
    Behavior on base { Fade {} }

    component Fade: ColorAnimation {
        duration: 260
    }

    // One of the four, or one made from the picture's or the picked colour.
    function paletteFor(name: string, dark: bool, tone = Config.theme.tone): var {
        const ready = (dark ? darkPalettes : lightPalettes)[name];
        const colour = Palette.readHex(name === "Custom" ? Config.theme.custom : tone);
        return ready ?? (colour ? (dark ? Palette.darkFrom(colour) : Palette.lightFrom(colour)) : (dark ? darkPalettes : lightPalettes).Sky);
    }

    // The accent's neighbour on the colour wheel, for a border that runs between the two.
    readonly property color second: {
        const c = Qt.color(homePalette.accent);
        return Qt.hsla((c.hslHue + 0.2) % 1, Math.max(c.hslSaturation, 0.45), c.hslLightness, 1);
    }
    readonly property var terminal: Palette.terminalFrom(homePalette, dark) // red, bright_red, ...

    readonly property string font: Config.theme.font
    readonly property int quick: 180 // popups and moving parts
    readonly property int hover: 120
    // As long, and along the same curve, as one workspace slides to the next (hypr/motion.lua).
    readonly property int glide: 360 * (({ slow: 1.7, fast: 0.55 })[Config.hyprland.pace] ?? 1)
    readonly property list<real> glideCurve: [0.2, 0, 0, 1, 1, 1]

    // Design pixels to screen pixels.
    function px(v: real): int {
        return Math.round(v * Config.theme.scale);
    }

    function radius(v: real): real {
        return v * Config.theme.scale * Config.theme.rounding;
    }

    // The text colour at a given strength, for hover and tile backgrounds.
    function tint(strength: real): color {
        return Qt.alpha(text, strength);
    }
}
