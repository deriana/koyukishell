pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // The one that is playing, or the last one that was.
    property MprisPlayer last: null
    readonly property list<MprisPlayer> all: Mpris.players.values
    readonly property MprisPlayer active: all.find(p => p.isPlaying) ?? (all.includes(last) ? last : all[0] ?? null)

    onActiveChanged: if (active)
        last = active

    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const minutes = Math.floor(s / 60) % 60;
        const tail = String(s % 60).padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${String(minutes).padStart(2, "0")}:${tail}` : `${minutes}:${tail}`;
    }
}
