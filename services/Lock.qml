pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.config

// Locks the session, and opens it again for the right password or finger.
Singleton {
    id: root

    property bool locked: false
    property real since: 0 // when it was
    property bool leaving: false // let in; the screen is fading out
    property bool secure: false // the compositor has covered every screen
    property bool checking: password.active
    property bool wrong: false
    property int misses: 0 // wrong tries, for the shake
    property string note: ""
    property bool finger: false // the reader is waiting for one
    property int fingerMisses: 0
    // Back to the desktop's colours while it fades out.
    Binding {
        target: Theme
        property: "locked"
        value: root.locked && !root.leaving
    }

    // Outlives a crash, so that the next start locks again.
    readonly property string mark: `${Quickshell.env("XDG_RUNTIME_DIR")}/koyuki-locked-${Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")}`

    function lock(): void {
        if (locked)
            return;
        wrong = leaving = false;
        note = "";
        fingerMisses = 0;
        finger = false;
        Panels.close();
        since = Date.now();
        locked = true;
        Quickshell.execDetached(["touch", mark]);
        reader.start();
    }

    function submit(text: string): void {
        if (!locked || leaving || password.active || text === "")
            return;
        wrong = false;
        note = "";
        password.typed = text;
        if (!password.start())
            fail("Could not check the password");
    }

    function fail(why: string): void {
        password.typed = "";
        wrong = true;
        misses++;
        if (why)
            note = why;
    }

    function letIn(): void {
        if (!locked || leaving)
            return;
        wrong = false;
        note = "";
        leaving = true;
        retry.stop();
        reader.abort();
        password.abort();
        Quickshell.execDetached(["rm", "-f", mark]);
        away.restart();
    }

    PamContext {
        id: password

        property string typed: ""

        configDirectory: Quickshell.shellPath("assets/pam.d")
        config: "password"
        onPamMessage: {
            if (responseRequired) {
                respond(typed);
                typed = "";
            } else if (message) {
                // Such as how long the account stays blocked.
                root.note = message;
            }
        }
        onCompleted: result => {
            if (result === PamResult.Success)
                root.letIn();
            else
                root.fail("");
        }
        onError: root.fail("Could not check the password")
    }

    PamContext {
        id: reader

        property real began: 0

        configDirectory: Quickshell.shellPath("assets/pam.d")
        config: "fingerprint"
        onActiveChanged: if (active)
            began = Date.now()
        onPamMessage: if (!messageIsError)
            root.finger = true
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.finger = false;
                root.letIn();
                return;
            }
            // It also gives up by itself after a while without a finger.
            if (result === PamResult.Failed && Date.now() - began < 9000 && ++root.fingerMisses >= 5) {
                root.finger = false;
                root.note = "Finger not recognised, use the password";
                return;
            }
            retry.restart();
        }
        onError: {
            root.finger = false;
            retry.restart();
        }
    }
    Timer {
        id: retry

        interval: 1000
        onTriggered: if (root.locked && !root.leaving)
            reader.start()
    }
    Timer {
        id: away

        interval: Theme.quick
        onTriggered: {
            root.locked = false;
            root.leaving = false;
        }
    }

    Process {
        running: true
        command: ["test", "-e", root.mark]
        onExited: code => {
            if (code === 0)
                root.lock();
        }
    }
}
