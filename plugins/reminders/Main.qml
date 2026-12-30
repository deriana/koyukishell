import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "words.js" as Words

// What is to be done and when, the focus timer, and the sounds. Kept in
// ~/.config/koyuki/reminders.json.
Scope {
    id: root

    property string folder: "" // set by Plugins
    readonly property string home: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/koyuki"
    readonly property list<var> items: store.items
    readonly property alias options: store
    property real now: Date.now()

    // For the bar.
    readonly property string barIcon: phase === "" ? "alarm" : phase === "focus" ? "timer" : "coffee"
    readonly property string barText: phase === "" ? "" : left(clock.left > 0 ? clock.left : clock.ends - now)
    readonly property bool barLit: running

    readonly property var sounds: [["chime", "Chime"], ["bell", "Bell"], ["drop", "Drop"], ["soft", "Soft"]]

    // The focus timer: "", focus, short or long.
    readonly property var clock: store.clock
    readonly property string phase: clock.phase ?? ""
    readonly property bool running: phase !== "" && clock.ends > 0
    readonly property var task: items.find(i => i.id === clock.item) ?? null
    readonly property int sessions: store.focused.day === today() ? store.focused.count : 0

    function today(): string {
        const d = new Date();
        return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
    }
    function left(ms: real): string {
        const s = Math.max(0, Math.ceil(ms / 1000));
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }
    function save(): void {
        file.writeAdapter();
    }

    // ---- Things to do

    function read(text: string): var {
        return Words.read(text, Date.now());
    }
    function add(text: string, instead = ""): bool {
        const item = read(text);
        if (item.text === "")
            return false;
        const old = items.find(i => i.id === instead);
        Object.assign(item, { id: old?.id ?? `${Date.now().toString(36)}${Math.floor(Math.random() * 1e6).toString(36)}`, on: true, done: false, sound: old?.sound ?? "", day: old?.day ?? "", count: old?.count ?? 0 });
        if (!old && item.kind === "every" && /\b(water|minum|air|drink)\b/i.test(item.text))
            item.sound = "drop";
        item.next = Words.next(item, Date.now());
        store.items = old ? items.map(i => i.id === old.id ? item : i) : [...items, item];
        save();
        plan();
        return true;
    }
    function change(id: string, what: var): void {
        store.items = items.map(i => i.id === id ? Object.assign({}, i, what) : i);
        save();
        plan();
    }
    function remove(id: string): void {
        store.items = items.filter(i => i.id !== id);
        save();
        plan();
    }
    function clearDone(): void {
        store.items = items.filter(i => !i.done);
        save();
    }
    function tick(item: var): void {
        if (item.kind === "todo") {
            change(item.id, { done: !item.done, next: item.done && item.at > Date.now() ? item.at : 0 });
        } else {
            const same = item.day === today();
            change(item.id, { day: today(), count: (same ? item.count : 0) + 1 });
        }
    }
    function flip(item: var): void {
        change(item.id, { on: !item.on, next: item.on ? 0 : Words.next(item, Date.now()) });
    }
    function countOf(item: var): int {
        return item.day === today() ? item.count : 0;
    }
    function about(item: var): string {
        if (item.kind === "todo")
            return item.done || !item.at ? "" : (item.next > item.at ? "Again " : "") + Words.moment(item.next || item.at, now);
        const count = countOf(item);
        return [item.kind === "every" ? `Every ${Words.span(item.every)}` : Words.rhythm(item), item.on && item.kind === "every" ? Words.moment(item.next, now).replace("Today", "next").replace("Tomorrow", "tomorrow") : "", count ? `${count} today` : ""].filter(t => t).join(", ");
    }
    function describe(item: var): string {
        return item.kind === "todo" ? (item.at ? Words.moment(item.at, Date.now()) : "") : Words.rhythm(item);
    }
    function phrase(item: var): string {
        return Words.phrase(item, Date.now());
    }

    function ring(item: var, late: bool): void {
        const again = { identifier: "again", text: "In 10 min", invoke: () => {
                hush();
                if (items.some(i => i.id === item.id))
                    change(item.id, { next: Date.now() + 600000, on: true });
            } };
        const done = { identifier: "done", text: "Done", invoke: () => {
                hush();
                const it = items.find(i => i.id === item.id);
                if (it && !it.done)
                    tick(it);
            } };
        tell({
            title: item.text,
            body: late ? `Was for ${Words.moment(item.next, Date.now())}` : item.kind === "every" ? (countOf(item) ? `${countOf(item)} today so far` : "Every " + Words.span(item.every)) : item.kind === "daily" ? Words.clock(item.time) : "It is time",
            symbol: iconOf(item),
            actions: [done, again]
        }, item.sound || store.sound);
    }
    function iconOf(item: var): string {
        return /\b(water|minum|air|drink)\b/i.test(item.text) ? "drop" : item.kind === "todo" ? "alarm" : "repeat";
    }

    // In quiet mode only if that is wanted.
    function tell(note: var, sound: string): void {
        const loud = !Config.notifications.quiet || store.quietToo;
        let said = null;
        const actions = (note.actions ?? []).map(a => Object.assign({}, a, { invoke: () => {
                a.invoke();
                Notifications.dismiss(said);
            } }));
        said = Notifications.say(Object.assign({ silent: true, stay: 30, urgent: Config.notifications.quiet && store.quietToo }, note, { actions: actions }));
        if (loud)
            play(sound);
    }

    // Rings what is due and waits for the next.
    function plan(): void {
        const time = Date.now();
        now = time;
        const due = !store.ring ? [] : items.filter(i => i.on && !i.done && i.next > 0 && i.next <= time);
        if (due.length > 0) {
            const changed = {}, ringing = [];
            for (const item of due) {
                const late = time - item.next;
                // What comes back anyway is not made up for after a long sleep.
                if (item.kind === "todo" || late < (item.kind === "every" ? 600000 : 3600000))
                    ringing.push([Object.assign({}, item), late > 300000]);
                changed[item.id] = item.kind === "todo" ? 0 : Words.next(item, time);
            }
            store.items = items.map(i => i.id in changed ? Object.assign({}, i, { next: changed[i.id] }) : i);
            save();
            ringing.forEach(([item, late]) => ring(item, late));
        }
        const coming = items.filter(i => i.on && !i.done && i.next > 0).map(i => i.next);
        // At least twice a minute, since a sleeping computer stops the wait.
        wait.interval = Math.max(50, Math.min(30000, ...coming.map(t => t - time)));
        wait.restart();
    }

    Timer {
        id: wait

        onTriggered: root.plan()
    }

    // ---- Focus

    function lengthOf(phase: string): real {
        return ({ focus: store.focus, short: store.pause, long: store.rest })[phase] * 60000;
    }
    function start(item = ""): void {
        store.clock = { phase: "focus", ends: Date.now() + lengthOf("focus"), left: 0, round: 1, item: item };
        now = Date.now();
        save();
    }
    function hold(): void {
        const time = Date.now();
        now = time;
        store.clock = Object.assign({}, clock, running ? { left: Math.max(1000, clock.ends - time), ends: 0 } : { ends: time + clock.left, left: 0 });
        save();
    }
    function stop(): void {
        hush();
        store.clock = {};
        save();
    }
    // The part after this one. Rounds end with the long break.
    function skip(go: bool): void {
        const from = phase, round = clock.round;
        const to = from !== "focus" ? "focus" : round >= store.rounds ? "long" : "short";
        const length = lengthOf(to);
        now = Date.now();
        store.clock = { phase: to, ends: go ? now + length : 0, left: go ? 0 : length, round: from === "focus" ? round : from === "long" ? 1 : round + 1, item: clock.item };
        save();
    }
    function finish(): void {
        const was = phase, late = Date.now() - clock.ends;
        if (was === "focus")
            store.focused = { day: today(), count: sessions + 1 };
        // Over long ago, with the computer asleep: nobody took that break.
        const go = store.goOn && late < 60000;
        skip(go);
        tell({
            title: was === "focus" ? "Time for a break" : "Back to it",
            body: was === "focus" ? `${phase === "long" ? store.rest : store.pause} minutes${task ? `. You were on ${task.text}` : ""}` : task ? task.text : `Round ${clock.round} of ${store.rounds}`,
            symbol: was === "focus" ? "coffee" : "timer",
            actions: go ? [] : [{ identifier: "go", text: "Start", invoke: () => {
                        hush();
                        if (root.phase !== "" && !root.running)
                            root.hold();
                    } }]
        }, was === "focus" ? store.breakSound || store.sound : store.sound);
    }
    // Keeps a paused clock in step with a length that is changed.
    function setLength(key: string, minutes: int): void {
        const whole = !running && phase !== "" && clock.left === lengthOf(phase);
        store[key] = minutes;
        if (whole)
            store.clock = Object.assign({}, clock, { left: lengthOf(phase) });
        save();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            root.now = Date.now();
            if (root.clock.ends <= root.now)
                root.finish();
        }
    }

    // ---- Sound

    function pathOf(sound: string): string {
        return sound.startsWith("/") ? sound : sounds.some(s => s[0] === sound) ? `${folder}/sounds/${sound}.ogg` : "";
    }
    function play(sound: string): void {
        const path = pathOf(sound);
        player.running = false;
        if (path === "")
            return;
        player.command = ["sh", "-c", 'if command -v ffplay > /dev/null; then exec timeout 30 ffplay -nodisp -autoexit -loglevel quiet -volume "$2" "$1"; else exec timeout 30 pw-play --volume "$(awk "BEGIN { print $2 / 100 }")" "$1"; fi', "sh", path, String(store.volume)];
        player.running = true;
    }
    function hush(): void {
        player.running = false;
    }
    // Lets a file be chosen, and hands it to "then".
    function choose(then: var): void {
        if (chooser.running)
            return;
        chooser.then = then;
        chooser.running = true;
    }

    Process {
        id: player
    }
    Process {
        id: chooser

        property var then: null

        command: ["sh", "-c", 'command -v zenity > /dev/null || exit 9; zenity --file-selection --title="Choose a sound" --filename="$(xdg-user-dir MUSIC 2> /dev/null || echo "$HOME")/" --file-filter="Sounds | *.mp3 *.ogg *.oga *.opus *.wav *.flac *.m4a *.MP3 *.WAV" 2> /dev/null']
        stdout: StdioCollector {
            id: chosen
        }
        onExited: code => {
            const path = chosen.text.trim();
            if (code === 9)
                Osd.say("Needs zenity to choose a file");
            else if (path.startsWith("/")) {
                then(path);
                root.play(path);
            }
        }
    }

    FileView {
        id: file

        path: root.home + "/reminders.json"
        blockLoading: true
        printErrors: false // missing until the first one
        onLoaded: Qt.callLater(root.plan) // what came due while nothing ran

        JsonAdapter {
            id: store

            property var items: []
            property var clock: ({}) // phase, ends or left, round, item
            property var focused: ({}) // day, count
            property int focus: 25 // minutes
            property int pause: 5
            property int rest: 15
            property int rounds: 4 // until the long break
            property bool goOn: false // the next part starts by itself
            property string sound: "chime" // one of the four, a path, or off
            property string breakSound: "bell"
            property int volume: 70
            property bool ring: true // off, only the list and the timer stay
            property bool quietToo: true // ring in quiet mode as well
        }
    }
    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", home]);
        plan();
    }
    Component.onDestruction: player.running = false

    IpcHandler {
        target: "reminders"

        function add(text: string): string {
            const item = root.read(text);
            return root.add(text) ? `${item.text}. ${root.describe(item)}`.replace(/\. $/, "") : "Nothing to remember in that";
        }
        function focus(): void {
            if (root.phase === "")
                root.start();
            else
                root.hold();
        }
    }
}
