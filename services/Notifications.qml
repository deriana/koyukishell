pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config

// Receives notifications. One program at a time can, so a test window leaves
// them to the real desktop, unless it was started with a bus of its own.
Singleton {
    id: root

    readonly property bool receiving: !Session.nested && !Quickshell.env("GREEN_HOUR_NESTED") || Quickshell.env("GREEN_HOUR_OWN_BUS") === "1"
    property list<var> items: [] // newest first
    property list<var> toasts: [] // those popped up now, oldest first
    property bool listOpen: false // nothing pops up while the list is on screen

    function dismiss(note: var): void {
        note.popped = false;
        items = items.filter(n => n !== note);
        note.source?.dismiss();
        tidy(note);
    }

    function clear(): void {
        for (const note of [...items])
            dismiss(note);
    }

    // Closes the pop-up and keeps the notification, unless it was only meant to pop up.
    function lower(note: var): void {
        note.popped = false;
        if (note.passing) {
            items = items.filter(n => n !== note);
            note.source?.expire();
        }
    }

    // Once its pop-up has faded out.
    function dropToast(note: var): void {
        toasts = toasts.filter(n => n !== note);
        tidy(note);
    }

    function tidy(note: var): void {
        if (!items.includes(note) && !toasts.includes(note))
            Qt.callLater(() => note.destroy());
    }

    function add(note: var): void {
        items = [note, ...items];
        while (items.length > 60)
            dismiss(items[items.length - 1]);
        pop(note);
    }

    function pop(note: var): void {
        if (listOpen || isMuted(note.app) || Config.notifications.quiet && !note.urgent)
            return;
        note.popped = true;
        if (!toasts.includes(note))
            toasts = [...toasts, note];
        // Four at most; the oldest makes room.
        const up = toasts.filter(n => n.popped);
        if (up.length > 4)
            lower(up[0]);
        if (Config.notifications.chime && !note.silent)
            Quickshell.execDetached(["sh", "-c", 'f=/usr/share/sounds/freedesktop/stereo/message.oga; [ -r "$f" ] && exec pw-play --volume 0.5 "$f"']);
    }

    // Such an app still reaches the list, but nothing pops up or sounds.
    function isMuted(app: string): bool {
        return app !== "" && Config.notifications.muted.includes(app);
    }

    function setMuted(app: string, on: bool): void {
        Config.notifications.muted = [...Config.notifications.muted.filter(a => a !== app), ...(on ? [app] : [])];
        Config.save();
        if (on)
            for (const note of toasts.filter(n => n.app === app))
                lower(note);
    }

    function press(note: var, action: var): void {
        note.popped = false;
        action.invoke();
    }

    // Goes to where it came from, if the app offers that.
    function open(note: var): void {
        const main = note.source?.actions.find(a => a.identifier === "default");
        if (main)
            press(note, main);
        else
            lower(note);
    }

    // One of the shell's own. Actions are { identifier, text, invoke }.
    function say(what: var): var {
        const note = maker.createObject(root, Object.assign({ time: Date.now() }, what));
        add(note);
        return note;
    }

    function test(): void {
        say({ title: "Rin", body: "New wallpaper looks great", symbol: "chat" });
    }

    function ago(time: real, now: real): string {
        const minutes = Math.floor((now - time) / 60000);
        return minutes < 1 ? "now" : minutes < 60 ? minutes + "m" : minutes < 1440 ? Math.floor(minutes / 60) + "h" : Math.floor(minutes / 1440) + "d";
    }

    // Some apps send markup whether or not it is wanted.
    function plain(text: string): string {
        const signs = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", "#39": "'", nbsp: " " };
        return text.replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|p|span|img)\b[^>]*>/gi, "").replace(/&(amp|lt|gt|quot|apos|#39|nbsp);/g, (_, name) => signs[name]).trim();
    }

    // Keeps what it says, so that it can fade out after the app has closed it.
    component Note: QtObject {
        id: note

        property Notification source: null
        property string app // empty for the shell itself
        property string title
        property string body
        property string picture // a photo or cover, filling the tile
        property string icon // the app's own
        property string symbol: "bell" // one of ours, when there is neither
        property real time
        property real stay: 0 // seconds, 0 for as set, -1 until dismissed
        property bool urgent: false
        property bool passing: false
        property bool silent: false
        property bool popped: false
        property list<var> actions: []

        function read(): void {
            const n = source;
            if (!n)
                return;
            const url = s => s.startsWith("/") ? "file://" + s : s;
            app = Apps.nameOf(n.desktopEntry || n.appName);
            title = root.plain(n.summary) || Apps.nameOf(n.desktopEntry || n.appName);
            body = root.plain(n.body);
            picture = url(n.image);
            icon = /^(\/|file:)/.test(n.appIcon) ? url(n.appIcon) : n.appIcon && Quickshell.iconPath(n.appIcon, true) || Apps.iconOf(n.desktopEntry || n.appName);
            urgent = n.urgency === NotificationUrgency.Critical;
            passing = n.transient;
            silent = n.hints["suppress-sound"] === true;
            stay = urgent && n.expireTimeout <= 0 ? -1 : n.expireTimeout > 0 ? Math.max(2, Math.min(60, n.expireTimeout / 1000)) : 0;
            actions = n.actions.filter(a => a.identifier !== "default" && a.text).slice(0, 3);
            time = Date.now();
        }

        // An app can change one that is already here, such as a download's progress.
        readonly property Connections watch: Connections {
            target: note.source
            function onSummaryChanged(): void {
                again.restart();
            }
            function onBodyChanged(): void {
                again.restart();
            }
            function onImageChanged(): void {
                again.restart();
            }
            function onActionsChanged(): void {
                again.restart();
            }
            function onClosed(): void {
                note.source = null;
                note.actions = [];
                note.popped = false;
                root.items = root.items.filter(n => n !== note);
                root.tidy(note);
            }
        }
        readonly property Timer again: Timer {
            interval: 1
            onTriggered: {
                const shown = note.popped;
                note.read();
                note.changed();
                if (!shown)
                    root.pop(note);
            }
        }

        signal changed
    }

    Component {
        id: maker

        Note {}
    }

    LazyLoader {
        active: root.receiving

        NotificationServer {
            keepOnReload: false
            bodySupported: true
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            onNotification: n => {
                // Sent in place of an earlier one: the same object comes again.
                const old = root.items.find(i => i.source === n);
                if (old) {
                    old.again.restart();
                    return;
                }
                n.tracked = true;
                const note = maker.createObject(root, { source: n });
                note.read();
                root.add(note);
            }
        }
    }

    // A trial: qs -c green-hour ipc call notifications test
    IpcHandler {
        target: "notifications"

        function test(): void {
            root.test();
        }

        function clear(): void {
            root.clear();
        }
    }
}
