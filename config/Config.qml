pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// User settings, stored in config.json. Saving the file applies it at once.
Singleton {
    id: root

    readonly property alias theme: adapter.theme
    readonly property alias profile: adapter.profile
    readonly property alias bar: adapter.bar
    readonly property alias plugins: adapter.plugins
    readonly property alias workspaces: adapter.workspaces
    readonly property alias notifications: adapter.notifications
    readonly property alias display: adapter.display
    readonly property alias apps: adapter.apps
    readonly property alias sound: adapter.sound
    readonly property alias battery: adapter.battery
    readonly property alias pictures: adapter.pictures
    readonly property alias lock: adapter.lock
    readonly property alias idle: adapter.idle
    readonly property alias weather: adapter.weather
    readonly property alias home: adapter.home
    readonly property alias calendar: adapter.calendar
    readonly property alias hyprland: adapter.hyprland
    readonly property Options defaults: Options {} // never loaded, so as written below

    // The time as a large clock shows it. Qt counts to 12 only with AM or PM beside.
    function clockText(date: date): string {
        return adapter.bar.clock === "12h" ? Qt.formatDateTime(date, "h:mm AP").split(" ")[0] : Qt.formatDateTime(date, adapter.bar.clock === "seconds" ? "HH:mm:ss" : "HH:mm");
    }

    function save(): void {
        file.writeAdapter();
    }

    // The first reader waits for the file. Otherwise everything is drawn once with the
    // defaults, and the bundled wallpaper flashes by at every start.
    Component.onCompleted: file.waitForJob()

    // For sliders, which change many times a second.
    function saveSoon(): void {
        later.restart();
    }

    Timer {
        id: later

        interval: 400
        onTriggered: root.save()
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

        Options {
            id: adapter
        }
    }

    component Options: JsonAdapter {
        property JsonObject theme: JsonObject {
            property string palette: "Auto" // Auto, Sky, Moss, Plum, Amber, Custom
            property string custom: "#b3bee2" // the colour behind Custom
            property string wallpaper: "stairs" // a bundled one by name, or a full path
            property string lockWallpaper: "" // the same for the lock screen; empty is the one above
            property bool apps: true // colours for terminals, GTK, Qt and more
            property bool motion: true // play a video or GIF; otherwise a still of it
            property bool motionOnBattery: true
            property bool motionAtLogin: false // SDDM shows a still unless this is on
            property string tone: "" // the main colour of a picture from a path, found by itself
            property string lockTone: "" // the same for the lock screen's, if that is another
            property string folder: "" // more pictures; empty is Wallpapers in the pictures folder
            property bool dark: true
            property real scale: 1 // grows text, icons and the bar together
            property real rounding: 1 // 0 is square
            property real opacity: 0.9 // of the bar and panels, 0.8 to 1
            property bool blur: true // what shows through them
            property int blurBy: 16 // pixels, 4 to 32
            property string font: "JetBrainsMono Nerd Font"
        }
        property JsonObject profile: JsonObject {
            property string name: "" // empty for the one you log in with; the picture is ~/.face
            property string banner: "wallpaper" // wallpaper, none, or the path of a picture
            property bool card: true // on top of quick settings
        }
        property JsonObject plugins: JsonObject {
            property list<string> on: ["reminders"] // the folder names of those in use
        }
        property JsonObject bar: JsonObject {
            property string position: "top" // top, bottom, left, right
            property string style: "pills" // pills, full
            // What it shows, and how.
            property bool launcher: true
            property string launcherAs: "logo" // logo, grid
            property bool workspaces: true
            property bool visualizer: true
            property string visualizerAs: "bars" // bars, thin, dots
            property bool song: true // while it plays, on a bar at the top or the bottom
            property string songAs: "title" // title, both
            property bool clockOn: true
            property string clock: "24h" // 24h, 12h, seconds
            property string date: "day" // day, short, long
            property bool dateOn: true
            property bool weather: false
            property bool tray: true // apps in the background, while there are any
            property string trayAs: "button" // button, icons
            property bool cpu: true
            property string cpuAs: "percent" // percent, meter, speed
            property bool temperature: true
            property string temperatureAs: "degrees" // degrees, meter
            property bool memory: true
            property string memoryAs: "percent" // percent, meter, gb
            property bool swap: false
            property bool storage: false
            property string storageAs: "percent" // percent, free
            property bool fan: false
            property bool graphics: false
            property bool network: false
            property bool volume: true
            property string volumeAs: "both" // both, icon, number
            property bool mic: true
            property bool chat: true
            property bool wifi: true
            property string wifiAs: "icon" // icon, name
            property bool bluetooth: true
            property string bluetoothAs: "icon" // icon, name
            property bool battery: true
            property string batteryAs: "percent" // percent, icon, time
            property bool bell: true
            property string bellAs: "dot" // dot, count
            property bool power: true
        }
        property JsonObject workspaces: JsonObject {
            property int count: 5 // always visible; the rest appear when used
            property string marks: "numbers" // numbers, kanji, dots
            property bool showEmpty: true
            property bool peek: true // list the windows under the pointer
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
        property JsonObject home: JsonObject {
            property bool clock: true // the time on the wallpaper, and below it:
            property bool alone: true // only while no window is in front
            property bool date: true
            property bool weather: true
            property bool holidays: true // the next day off, in its last week
            property string size: "large" // small, medium, large
            property string place: "bottom-left" // top-left, top-right, center, bottom-left, bottom-right
        }
        property JsonObject lock: JsonObject {
            property string size: "large" // the clock: small, medium, large
            property string place: "center" // center, left
            property bool date: true
            property bool blur: false
            property string notes: "count" // what came in: count, text, off
            property bool music: true // what plays, with its buttons
            property bool lyrics: true // there too, if they are on for the player
        }
        property JsonObject weather: JsonObject {
            property string place: "" // its name; empty for no weather
            property bool find: true // without one, go by where the internet connection is
            property bool found: false // the place above came from that
            property real latitude: 0
            property real longitude: 0
            property string unit: "c" // c, f
            property bool lock: true // on the lock screen
        }
        property JsonObject calendar: JsonObject {
            property string holidays: "auto" // auto: where the time zone is, none, or a country such as ID
        }
        property JsonObject idle: JsonObject {
            property bool dim: true // darken for 15 seconds first
            property int lockAfter: 10 // minutes, 0 for never
            property int screenOff: 60 // seconds once locked, 0 for never
            property int sleepAfter: 30 // minutes, 0 for never; music also stops it
            property bool lockOnSleep: true
            property string lid: "sleep" // when it closes: sleep, lock, nothing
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
            property bool record: false // the cover as a turning record, beside the music
            property bool lyrics: false // beside the music; asks lrclib.net for them
        }
        property JsonObject apps: JsonObject {
            property string terminal: "kitty" // or the first there is, if not installed
            property var login: [] // desktop ids of what opens after a login
        }
        property JsonObject display: JsonObject {
            property int step: 5 // percent for one press of a brightness key
            property int nightTemperature: 4200 // kelvin, lower is warmer
            property bool nightAuto: false // on from 18:00 to 06:00
            property real scale: 1 // of every screen without a choice of its own below
            property string main: "" // the screen new windows open on, by what it is; empty is the one in use
            property var screens: ({}) // by what it is: { mode, scale, turn, off, mirror, x, y }
        }
        // Only what was changed here. Everything else stays as the Hyprland config has it.
        property JsonObject hyprland: JsonObject {
            property var options: ({}) // such as "general.gaps_in": 5
            property bool floating: false // windows open over each other, not side by side
            property bool blur: true // behind windows that are see-through
            property real opacity: 0.95 // of windows, 0.6 to 1; terminals have their own
            property bool gradient: true // the border of the window in use, in two colours
            property string pace: "normal" // of animations: slow, normal, fast
        }
    }
}
