pragma Singleton

import Quickshell

// The settings window: whether it is open, and on which page.
Singleton {
    property bool open: false
    property string page: "Display"
    property string hit: "" // the row to point at, after a search

    function show(name = "", row = ""): void {
        if (name)
            page = name;
        hit = row;
        Panels.close();
        open = true;
    }
}
