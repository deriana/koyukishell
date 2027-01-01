pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.config

// What happens when nobody is there: dim, lock, screen off, sleep. Also locks before
// the computer sleeps. Off in the nested test window, which is idle most of the time.
Singleton {
    id: root

    readonly property bool on: !Quickshell.env("KOYUKI_NESTED") && !Session.nested
    // Caffeine: no dimming, locking or sleeping by itself. The lid and the lock key still
    // work, and a locked screen still turns off. Gone after a restart of the shell.
    property bool awake: false
    onAwakeChanged: if (awake)
        dim = false
    property bool dim: false // a dark veil shortly before the first step
    property bool away: false // nobody is there, so nothing needs to move
    property bool dark: false // the screens were turned off
    readonly property int lockAfter: Config.idle.lockAfter * 60
    readonly property int sleepAfter: Config.idle.sleepAfter * 60
    readonly property int first: Math.min(...[lockAfter, sleepAfter].filter(s => s > 0))
    readonly property bool sleepReady: hold.running // the computer waits for us before it sleeps

    // Only here so that the shell starts it.
    function begin(): void {
    }

    // Told by a key bind for the lid switch. The computer itself would sleep, so
    // for anything else it is asked to leave the lid alone.
    function lidClosed(): void {
        Desktop.place(); // with another screen, the laptop's own goes dark
        if (on && Config.idle.lid === "lock")
            Lock.lock();
    }
    Process {
        running: root.on && Desktop.whole && Config.idle.lid !== "sleep"
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=Koyuki Shell", "--why=The lid does something else", "cat"]
        stdinEnabled: true // closes with the shell, and ends it
    }

    function screens(lit: bool): void {
        dark = !lit;
        Hyprland.dispatch(`hl.dsp.dpms({ action = "${lit ? "enable" : "disable"}" })`);
    }

    // Programs that ask to stay awake, such as a playing video, stop all of these.
    IdleMonitor {
        enabled: root.on && !root.awake && Config.idle.dim && isFinite(root.first) && !Lock.locked
        timeout: Math.max(5, root.first - 15)
        onIsIdleChanged: root.dim = isIdle
    }
    IdleMonitor {
        enabled: root.on && !root.awake
        timeout: isFinite(root.first) ? Math.max(5, root.first - 15) : 600
        onIsIdleChanged: root.away = isIdle
    }
    IdleMonitor {
        enabled: root.on && !root.awake && root.lockAfter > 0
        timeout: Math.max(1, root.lockAfter)
        onIsIdleChanged: if (isIdle)
            Lock.lock()
    }
    IdleMonitor {
        // Nobody is reading a locked screen.
        enabled: root.on && Lock.locked && Config.idle.screenOff > 0
        timeout: Math.max(1, Config.idle.screenOff)
        onIsIdleChanged: root.screens(!isIdle)
    }
    IdleMonitor {
        enabled: root.on && !root.awake && root.sleepAfter > 0 && !Players.playing
        timeout: Math.max(1, root.sleepAfter)
        onIsIdleChanged: if (isIdle)
            Session.sleep()
    }

    // The computer waits a few seconds for this before it sleeps, so that the lock
    // screen is up by then and nothing shows when it wakes.
    Process {
        id: hold

        running: root.on && Config.idle.lockOnSleep
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=Koyuki Shell", "--why=Lock the screen first", "cat"]
        stdinEnabled: true // closes with the shell, and ends it
    }
    Process {
        running: root.on
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("Manager.PrepareForSleep (true")) {
                    if (Config.idle.lockOnSleep)
                        Lock.lock();
                    release.restart();
                } else if (line.includes("Manager.PrepareForSleep (false")) {
                    release.stop();
                    root.screens(true);
                    hold.running = Config.idle.lockOnSleep;
                } else if (line.includes("login1.Session.Lock (") && line.includes(`/session/${root.path}:`)) {
                    Lock.lock();
                } else if (line.includes("login1.Session.Unlock (") && line.includes(`/session/${root.path}:`)) {
                    Lock.letIn();
                }
            }
        }
    }
    // As logind writes a session's id in a path: a leading digit becomes _3 and the digit.
    readonly property string path: (Quickshell.env("XDG_SESSION_ID") ?? "").replace(/^\d/, d => `_3${d}`)

    Timer {
        id: release

        // Until every screen is covered, or almost as long as the computer waits.
        property int waited: 0

        interval: 100
        repeat: true
        onRunningChanged: waited = 0
        onTriggered: if (Lock.secure || ++waited > 40) {
            stop();
            hold.running = false;
        }
    }
}
