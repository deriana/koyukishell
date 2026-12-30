pragma Singleton

import QtQuick
import Quickshell

// Decides when the small volume, microphone or brightness card shows: after any
// change, whoever made it, except one made with a slider that is already in view.
Singleton {
    id: root

    property string kind: "volume" // volume, mic, brightness, text
    property string text: ""
    property string icon: "" // likewise
    property string swatch: "" // a colour to show beside the text
    property bool shown: false
    property bool quiet: false // a popup with these sliders is open
    property bool held: false // the pointer is on the card

    function show(what: string): void {
        if (quiet || Lock.locked)
            return;
        kind = what;
        shown = true;
        fade.restart();
    }

    function say(what: string, colour = "", picture = ""): void {
        text = what;
        swatch = colour;
        icon = picture;
        kind = "text";
        shown = true;
        fade.restart();
    }

    onQuietChanged: if (quiet)
        shown = false
    onHeldChanged: if (!held && shown)
        fade.restart()

    Timer {
        id: fade

        interval: 1600
        onTriggered: if (!root.held)
            root.shown = false
    }

    // Another device brings its own volume, which is not a change to tell about.
    Timer {
        id: settle

        interval: 1200
        running: true
    }
    Connections {
        target: Audio
        function onSinkChanged(): void {
            settle.restart();
        }
        function onSourceChanged(): void {
            settle.restart();
        }
        function onVolumeChanged(): void {
            if (!settle.running)
                root.show("volume");
        }
        function onMutedChanged(): void {
            if (!settle.running)
                root.show("volume");
        }
        function onMicMutedChanged(): void {
            if (!settle.running)
                root.show("mic");
        }
    }
    Connections {
        target: Brightness
        function onPercentChanged(): void {
            if (!settle.running)
                root.show("brightness");
        }
    }
}
