pragma Singleton

import QtQuick

// Stands in for the shell's own Theme, which needs Quickshell. "koyuki login" writes
// the colours in use to theme.conf; without them this is the Sky palette.
QtObject {
    property real scale: 1
    readonly property real rounding: Number(config.rounding || 1)
    readonly property string font: config.font || "JetBrainsMono Nerd Font"

    readonly property color solid: config.solid || "#2a3c4d"
    readonly property color field: config.field || "#22313f"
    readonly property color accent: config.accent || "#b3bee2"
    readonly property color ink: config.ink || "#263746"
    readonly property color text: config.text || "#f7e6da"
    readonly property color sub: config.sub || "#ccd6e0"
    readonly property color alert: config.alert || "#ecc3ca"
    readonly property color base: config.base || "#3f576b"

    function px(v: real): int {
        return Math.round(v * scale);
    }
    function radius(v: real): real {
        return v * scale * rounding;
    }
    function tint(strength: real): color {
        return Qt.alpha(text, strength);
    }
}
