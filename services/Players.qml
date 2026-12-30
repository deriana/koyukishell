pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // Picked by hand in the music popup; kept until that player closes.
    property MprisPlayer chosen: null
    // Otherwise the one that is playing, or the last one that was.
    readonly property MprisPlayer playing: all.find(p => p.isPlaying) ?? null
    property MprisPlayer last: null
    // playerctld only repeats the other players.
    readonly property var all: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld"))
    readonly property MprisPlayer active: all.includes(chosen) ? chosen : playing ?? (all.includes(last) ? last : all[0] ?? null)

    onPlayingChanged: if (playing)
        last = playing

    function choose(player: MprisPlayer): void {
        chosen = player;
    }

    // Starting one player pauses the others, so only one is heard.
    function toggle(player: MprisPlayer): void {
        if (!player.isPlaying)
            all.filter(p => p !== player && p.isPlaying && p.canPause).forEach(p => p.pause());
        player.togglePlaying();
    }

    function iconFor(player: MprisPlayer): string {
        const entry = DesktopEntries.applications.values.length > 0 && player ? DesktopEntries.heuristicLookup(player.desktopEntry || player.identity) : null;
        return entry?.icon ? Quickshell.iconPath(entry.icon, true) : "";
    }

    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const minutes = Math.floor(s / 60) % 60;
        const tail = String(s % 60).padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${String(minutes).padStart(2, "0")}:${tail}` : `${minutes}:${tail}`;
    }
}
