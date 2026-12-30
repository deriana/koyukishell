pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Freezes the screen first, so menus and moving things can be caught, then
// cuts the wanted part out of that picture.
Singleton {
    id: root

    readonly property string frozen: `${Quickshell.env("XDG_RUNTIME_DIR")}/green-hour-shot-${Quickshell.env("WAYLAND_DISPLAY")}.ppm`
    property list<rect> windows: [] // topmost first, on the frozen screen
    property bool video: false // choosing what to record instead
    property bool sound: true // recorded too
    property var last: null // { saved, file, width, height }

    signal taken

    function start(film: bool): void {
        const monitor = Hyprland.focusedMonitor;
        if (!monitor || freezer.running || Panels.open === "screenshot")
            return;
        video = film;
        freezer.origin = Qt.point(monitor.x, monitor.y);
        freezer.workspaces = [monitor.activeWorkspace?.id, monitor.lastIpcObject.specialWorkspace?.id || undefined];
        freezer.command = ["sh", "-c", 'umask 077; timeout 5 grim -t ppm -o "$1" "$2" && hyprctl clients -j', "sh", monitor.name, frozen];
        freezer.running = true;
    }

    // The area is in pixels of the frozen picture.
    function take(area: rect, save: bool): void {
        const size = `${area.width}x${area.height}`;
        const name = `Screenshot_${Qt.formatDateTime(new Date(), "yyyy-MM-dd_hh.mm.ss")}.png`;
        cutter.shot = { saved: save, width: area.width, height: area.height };
        // Prints the file it made. One that is only copied stays in memory, not on disk.
        cutter.command = ["sh", "-c", `umask 077
            if [ "$4" = save ]; then dir=$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots; else dir=$XDG_RUNTIME_DIR/green-hour-shots; rm -rf "$dir"; fi
            mkdir -p "$dir" && magick "$1" -crop "$2" +repage "$dir/$3" && rm -f "$1" && wl-copy --type image/png < "$dir/$3" && printf %s "$dir/$3"`, "sh", frozen, `${size}+${area.x}+${area.y}`, name, save ? "save" : "copy"];
        cutter.running = true;
    }

    // Drawing on it writes over the same file.
    function edit(): void {
        if (last)
            Quickshell.execDetached(["sh", "-c", 'command -v satty >/dev/null && exec satty --filename "$1" --output-filename "$1" --copy-command wl-copy || exec xdg-open "$1"', "sh", last.file]);
    }

    function forget(): void {
        Quickshell.execDetached(["rm", "-f", frozen]);
    }

    Process {
        id: freezer

        property point origin
        property var workspaces: []

        stdout: StdioCollector {
            id: clients
        }
        onExited: code => {
            if (code !== 0) {
                console.warn("Screenshot: could not capture the screen");
                return;
            }
            const seen = JSON.parse(clients.text).filter(c => c.mapped && !c.hidden && workspaces.includes(c.workspace.id));
            // Floating windows are above tiled ones; then the last used comes first.
            seen.sort((a, b) => b.fullscreen - a.fullscreen || b.floating - a.floating || a.focusHistoryID - b.focusHistoryID);
            root.windows = seen.map(c => Qt.rect(c.at[0] - origin.x, c.at[1] - origin.y, c.size[0], c.size[1]));
            Panels.show("screenshot");
        }
    }

    Process {
        id: cutter

        property var shot: null

        stdout: StdioCollector {
            id: made
        }
        onExited: code => {
            if (code !== 0) {
                console.warn("Screenshot: could not save the picture");
                return;
            }
            root.last = Object.assign({ file: made.text }, shot);
            root.taken();
        }
    }
}
