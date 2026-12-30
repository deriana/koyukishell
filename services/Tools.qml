pragma Singleton

import QtQuick
import Quickshell

// Small tools of the shell itself, found in the launcher beside the apps.
Singleton {
    readonly property list<var> all: [
        { name: Recorder.recording ? "Stop recording" : "Record screen", icon: "record", words: "video capture rekam layar", run: () => Recorder.recording ? Recorder.stop() : shoot(true) },
        { name: Idle.awake ? "Turn caffeine off" : "Caffeine", icon: "coffee", words: "stay awake keep on jangan tidur", run: () => Idle.awake = !Idle.awake },
        { name: "Settings", icon: "sliders", words: "preferences options pengaturan setelan", run: () => Settings.show() },
        { name: "Colour picker", icon: "drop", words: "color hex pick warna", run: () => ColourPicker.start() },
        { name: "Emoji", icon: "smile", words: "smiley symbols emoticon", run: () => Panels.show("emoji") },
        { name: "Screenshot", icon: "picture", words: "capture tangkap layar", run: () => shoot(false) }
    ]

    // The launcher fades out first, so it is not in the picture.
    function shoot(film: bool): void {
        soon.film = film;
        soon.restart();
    }

    Timer {
        id: soon

        property bool film: false

        interval: 300
        onTriggered: Screenshot.start(film)
    }

    // Only when asked for; without a search the list is just apps.
    function search(text: string): list<var> {
        const wanted = text.trim().toLowerCase();
        if (wanted.length < 2)
            return [];
        return all.filter(t => (" " + t.name.toLowerCase() + " " + t.words).includes(" " + wanted));
    }
}
