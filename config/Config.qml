pragma Singleton

import Quickshell
import Quickshell.Io

// User settings, stored in config.json. Saving the file applies it at once.
Singleton {
    readonly property alias theme: adapter.theme
    readonly property alias bar: adapter.bar
    readonly property alias workspaces: adapter.workspaces
    readonly property alias notifications: adapter.notifications
    readonly property alias display: adapter.display
    readonly property alias apps: adapter.apps
    readonly property alias sound: adapter.sound
    readonly property alias battery: adapter.battery
    readonly property alias pictures: adapter.pictures
    readonly property alias lock: adapter.lock
    readonly property alias idle: adapter.idle

    function save(): void {
        file.writeAdapter();
    }

    FileView {
        id: file

        path: Quickshell.shellPath("config.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property JsonObject theme: JsonObject {
                property string palette: "Auto" // Auto, Sky, Moss, Plum, Amber, Custom
                property string custom: "#b3bee2" // the colour behind Custom
                property string wallpaper: "stairs" // a bundled one by name, or a full path
                property string tone: "" // the main colour of a picture from a path, found by itself
                property string folder: "" // more pictures; empty is Wallpapers in the pictures folder
                property bool dark: true
                property real scale: 1 // grows text, icons and the bar together
                property real rounding: 1 // 0 is square
                property real opacity: 0.9 // of the bar and panels, 0.8 to 1
                property bool blur: true // what shows through them
                property int blurBy: 16 // pixels, 4 to 32
                property string font: "JetBrainsMono Nerd Font"
            }
            property JsonObject bar: JsonObject {
                property string position: "top" // top, bottom, left, right
                property bool visualizer: true
                property string clock: "24h" // 24h, 12h, seconds
                property string date: "day" // day, short, long
                property bool cpu: true
                property bool memory: true
            }
            property JsonObject workspaces: JsonObject {
                property int count: 5 // always visible; the rest appear when used
                property string marks: "numbers" // numbers, kanji, dots
                property bool showEmpty: true
            }
            property JsonObject notifications: JsonObject {
                property bool quiet: false // nothing pops up, except what is urgent
                property bool bodies: true // show what a message says
                property bool chime: true
                property bool devices: true // say when something is plugged in or out
                property list<string> muted: [] // apps that only go to the list, by name
                property string position: "top-right" // top-right, top, bottom-right
                property int stay: 5 // seconds
            }
            property JsonObject lock: JsonObject {
                property string size: "large" // the clock: small, medium, large
                property bool date: true
                property bool blur: false
            }
            property JsonObject idle: JsonObject {
                property bool dim: true // darken for 15 seconds first
                property int lockAfter: 10 // minutes, 0 for never
                property int screenOff: 60 // seconds once locked, 0 for never
                property int sleepAfter: 30 // minutes, 0 for never; music also stops it
                property bool lockOnSleep: true
            }
            property JsonObject pictures: JsonObject {
                property string sort: "favorites" // favorites, relevance, toplist, date_added
                property string kind: "all" // all, anime, general
                property string shape: "landscape" // landscape, 16x9, 16x10, 21x9, any
                property string least: "1920x1080" // smallest size, or any
                property string colour: "" // one of Wallhaven's own, like 0066cc
            }
            property JsonObject battery: JsonObject {
                property int low: 20 // percent; warns again at 10 and 5
            }
            property JsonObject sound: JsonObject {
                property int step: 5 // percent for one press of a volume key
            }
            property JsonObject apps: JsonObject {
                property string terminal: "foot"
            }
            property JsonObject display: JsonObject {
                property int step: 5 // percent for one press of a brightness key
                property int nightTemperature: 4200 // kelvin, lower is warmer
            }
        }
    }
}
