pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Copies of the settings, made and brought back by bin/koyuki.
Singleton {
    id: root

    property string said: "" // what came of the last one
    property list<var> copies: [] // { path, name }, newest first
    readonly property bool busy: work.running

    function refresh(): void {
        list.running = true;
    }

    function save(): void {
        Config.save(); // with the options that are newer than the file
        run("backup");
    }

    function restore(path: string): void {
        run("restore", path);
    }

    function run(...words): void {
        if (work.running)
            return;
        said = "";
        work.command = [Quickshell.shellPath("bin/koyuki"), ...words];
        work.running = true;
    }

    Process {
        id: work

        stdout: StdioCollector {
            onStreamFinished: if (text.trim())
                root.said = text.trim()
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim())
                root.said = text.trim().replace(/^koyuki: /, "")
        }
        onExited: root.refresh()
    }
    Process {
        id: list

        command: [Quickshell.shellPath("bin/koyuki"), "backups"]
        stdout: StdioCollector {
            onStreamFinished: root.copies = text.trim().split("\n").filter(l => l).map(path => {
                const t = path.match(/(\d{4})-(\d\d)-(\d\d)-(\d\d)(\d\d)\d\d\.tar\.gz$/);
                return { path: path, name: t ? `${t[3]}/${t[2]}/${t[1]} ${t[4]}:${t[5]}` : path.split("/").pop() };
            })
        }
    }
}
