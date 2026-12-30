//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.lock
import qs.modules.notifications
import qs.modules.osd
import qs.modules.panels
import qs.modules.settings
import qs.modules.wallpaper

ShellRoot {
    id: root

    Variants {
        id: screens

        model: Quickshell.screens

        Scope {
            id: perScreen

            required property ShellScreen modelData
            property alias bar: bar

            Wallpaper {
                screen: perScreen.modelData
            }
            Bar {
                id: bar

                screen: perScreen.modelData
            }
        }
    }

    Launcher {}
    ClipboardPanel {}
    WallpaperPanel {}
    DesktopMenu {}
    Overview {}
    SwitcherPanel {}
    Toasts {}
    LockScreen {}
    DimVeil {}
    OsdCard {}
    Component.onCompleted: {
        Idle.begin();
        Battery.begin();
        Recorder.begin();
        Glass.begin();
        Devices.begin();
        Desktop.begin();
        Login.begin();
        // The desktop itself takes a change to these files at the next restart, not while
        // they are being worked on.
        Quickshell.watchFiles = !AppColours.own;
        AppColours.begin();
        Startup.begin();
        Plugins.begin();
    }
    ScreenshotPanel {}
    EmojiPanel {}
    ScreenshotCard {}

    LazyLoader {
        active: Settings.open

        SettingsWindow {}
    }

    // On the screen in use.
    function toggleBar(name: string): void {
        const focused = screens.instances.find(s => s.modelData.name === Hyprland.focusedMonitor?.name);
        (focused ?? screens.instances[0]).bar.toggle(name);
    }

    // For key binds: hl.dsp.global("quickshell:launcher")
    GlobalShortcut {
        name: "launcher"
        description: "Open the app launcher"
        onPressed: Panels.toggle("launcher")
    }
    // A tap of the modifier alone. Bind "press" to it going down, "tap" to it
    // coming up, and "interrupt" to a click with it held.
    GlobalShortcut {
        name: "launcherPress"
        description: "Get ready to open the app launcher"
        onPressed: tap.restart()
    }
    GlobalShortcut {
        name: "launcherInterrupt"
        description: "Do not open the app launcher this time"
        onPressed: tap.stop()
    }
    GlobalShortcut {
        name: "launcherTap"
        description: "Open the app launcher, after a short press"
        // A bind to a key coming up arrives as a release.
        onReleased: {
            if (tap.running)
                Panels.toggle("launcher");
            tap.stop();
        }
    }
    Timer {
        id: tap

        interval: 350
    }
    GlobalShortcut {
        name: "clipboard"
        description: "Open the clipboard history"
        onPressed: Panels.toggle("clipboard")
    }
    GlobalShortcut {
        name: "wallpaper"
        description: "Choose the wallpaper and colours"
        onPressed: Panels.toggle("wallpaper")
    }

    GlobalShortcut {
        name: "overview"
        description: "See all workspaces"
        onPressed: Panels.toggle("overview")
    }
    // Bind "next" and "previous" with a modifier, and "done" to letting go of it.
    GlobalShortcut {
        name: "switcherNext"
        description: "Switch to the next window"
        onPressed: Switcher.step(1)
    }
    GlobalShortcut {
        name: "switcherPrevious"
        description: "Switch to the previous window"
        onPressed: Switcher.step(-1)
    }
    GlobalShortcut {
        name: "switcherDone"
        description: "Go to the chosen window"
        onPressed: Switcher.finish()
        onReleased: Switcher.finish()
    }
    // For swipes, which repeat: these do nothing the second time.
    GlobalShortcut {
        name: "overviewOpen"
        description: "See all workspaces, if not already"
        onPressed: {
            if (Panels.open === "")
                Panels.show("overview");
        }
    }
    GlobalShortcut {
        name: "overviewClose"
        description: "Leave the view of all workspaces"
        onPressed: {
            if (Panels.open === "overview")
                Panels.close();
        }
    }
    GlobalShortcut {
        name: "screenshot"
        description: "Take a screenshot"
        onPressed: Screenshot.start(false)
    }

    GlobalShortcut {
        name: "volumeUp"
        description: "Turn the volume up"
        onPressed: {
            Audio.nudge(Config.sound.step);
            Osd.show("volume");
        }
    }
    GlobalShortcut {
        name: "volumeDown"
        description: "Turn the volume down"
        onPressed: {
            Audio.nudge(-Config.sound.step);
            Osd.show("volume");
        }
    }
    GlobalShortcut {
        name: "mute"
        description: "Turn the sound off or on"
        onPressed: {
            Audio.toggleMute();
            Osd.show("volume");
        }
    }
    GlobalShortcut {
        name: "micMute"
        description: "Turn the microphone off or on"
        onPressed: {
            Audio.toggleMic();
            Osd.show("mic");
        }
    }
    GlobalShortcut {
        name: "brightnessUp"
        description: "Make the screen brighter"
        onPressed: {
            Brightness.nudge(Config.display.step);
            Osd.show("brightness");
        }
    }
    GlobalShortcut {
        name: "brightnessDown"
        description: "Make the screen darker"
        onPressed: {
            Brightness.nudge(-Config.display.step);
            Osd.show("brightness");
        }
    }
    GlobalShortcut {
        name: "emoji"
        description: "Pick an emoji"
        onPressed: Panels.toggle("emoji")
    }
    GlobalShortcut {
        name: "colourPicker"
        description: "Copy a colour from the screen"
        onPressed: ColourPicker.start()
    }
    GlobalShortcut {
        name: "record"
        description: "Record the screen, or stop"
        onPressed: Recorder.recording ? Recorder.stop() : Screenshot.start(true)
    }
    GlobalShortcut {
        name: "lock"
        description: "Lock the screen"
        onPressed: Lock.lock()
    }
    GlobalShortcut {
        name: "notifications"
        description: "Open the notification list"
        onPressed: root.toggleBar("notifications")
    }
    GlobalShortcut {
        name: "notificationsClear"
        description: "Clear all notifications"
        onPressed: Notifications.clear()
    }
    GlobalShortcut {
        name: "quick"
        description: "Open quick settings"
        onPressed: root.toggleBar("quick")
    }
    GlobalShortcut {
        name: "reminders"
        description: "Open the reminders"
        onPressed: {
            if (Plugins.running.reminders)
                root.toggleBar("plugin:reminders");
        }
    }
    GlobalShortcut {
        name: "power"
        description: "Open the power menu"
        onPressed: root.toggleBar("power")
    }
    GlobalShortcut {
        name: "mediaToggle"
        description: "Play or pause"
        onPressed: {
            if (Players.active)
                Players.toggle(Players.active);
        }
    }
    GlobalShortcut {
        name: "mediaNext"
        description: "Next song"
        onPressed: Players.active?.next()
    }
    GlobalShortcut {
        name: "mediaPrevious"
        description: "Previous song"
        onPressed: Players.active?.previous()
    }
    GlobalShortcut {
        name: "mediaStop"
        description: "Stop playing"
        onPressed: Players.active?.stop()
    }
    // Leaves the view of all workspaces, or without it locks the screen.
    GlobalShortcut {
        name: "swipeDown"
        description: "Leave all workspaces, or lock"
        onPressed: {
            if (Panels.open === "overview")
                Panels.close();
            else
                Lock.lock();
        }
    }
    GlobalShortcut {
        name: "settings"
        description: "Open the settings"
        onPressed: Settings.open ? Settings.open = false : Settings.show()
    }
    GlobalShortcut {
        name: "lidClosed"
        description: "Do what the settings say about the closed lid"
        onPressed: Idle.lidClosed()
    }
    GlobalShortcut {
        name: "lidOpened"
        description: "Light the laptop's screen again"
        onPressed: Desktop.place()
    }
    GlobalShortcut {
        name: "notificationsTest"
        description: "Send a trial notification"
        onPressed: Notifications.test()
    }

    // qs -c koyuki ipc call screenshot start
    IpcHandler {
        target: "screenshot"

        function start(): void {
            Screenshot.start(false);
        }
    }

    // qs -c koyuki ipc call settings open Bar
    IpcHandler {
        target: "settings"

        function open(page: string): void {
            Settings.show(page);
        }
    }

    // What the login screen should look like; "koyuki login" asks for it.
    IpcHandler {
        target: "login"

        function theme(): string {
            return Login.look;
        }
        function picture(): string {
            return Login.picture;
        }
        function video(): string {
            return Login.video;
        }
    }

    // Opens a panel: qs -c koyuki ipc call panels toggle launcher
    IpcHandler {
        target: "panels"

        function toggle(name: string): void {
            Panels.toggle(name);
        }
    }

    // Opens a popup on the focused screen: qs -c koyuki ipc call bar toggle calendar
    IpcHandler {
        target: "bar"

        function toggle(name: string): void {
            root.toggleBar(name);
        }
    }
}
