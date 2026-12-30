pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The words of the song that plays, from LRCLIB. It is asked only while they are on
// screen, and is told the title, the artist and the length.
Singleton {
    id: root

    property int viewers: 0 // how many panels show them
    property string status: "" // "", loading, ready, none, instrumental, offline
    property var lines: [] // { at, text }, in seconds; "at" is -1 when it is not known
    readonly property bool timed: lines.length > 0 && lines[0].at >= 0
    readonly property MprisPlayer player: Players.active
    readonly property string track: {
        const title = player?.trackTitle ?? "";
        const length = player?.lengthSupported ? Math.round(player.length) : 0;
        return title ? JSON.stringify([title, player.trackArtist ?? "", length]) : "";
    }

    property var known: ({}) // answers of this session, by track
    property string shown: "" // the track that "lines" belong to
    property var request: null

    function indexAt(seconds: real): int {
        if (!timed)
            return -1;
        let index = -1;
        while (index + 1 < lines.length && lines[index + 1].at <= seconds + 0.15)
            index++;
        return index;
    }

    function retry(): void {
        shown = "";
        later.restart();
    }

    // Browsers give the name of the video and of the channel.
    function tidy(name: string): string {
        return name.replace(/\s*[([][^)\]]*\b(official|video|audio|lyrics?|visuali[sz]er|mv|m\/v|hd|4k|remaster(ed)?)\b[^)\]]*[)\]]/gi, "").replace(/\s+-\s+topic$/i, "").replace(/vevo$/i, "").trim();
    }

    function parse(text: string): var {
        const found = [];
        for (const row of text.split("\n")) {
            // A line that comes back has more than one time.
            const stamps = row.match(/\[\d+:\d+(\.\d+)?\]/g) ?? [];
            const words = row.replace(/\[[^\]]*\]/g, "").trim();
            for (const stamp of stamps) {
                const [minutes, seconds] = stamp.slice(1, -1).split(":").map(Number);
                found.push({ at: minutes * 60 + seconds, text: words });
            }
        }
        return found.sort((a, b) => a.at - b.at);
    }

    function finish(key: string, state: string, words: var): void {
        if (state !== "offline")
            known[key] = { status: state, lines: words };
        if (key !== shown)
            return;
        lines = words;
        status = state;
    }

    // Goes through the ways to ask until one has an answer.
    function ask(key: string, ways: var, length: int): void {
        if (ways.length === 0) {
            finish(key, "none", []);
            return;
        }
        const job = new XMLHttpRequest();
        request = job;
        job.onreadystatechange = () => {
            if (job.readyState !== XMLHttpRequest.DONE || request !== job)
                return;
            request = null;
            if (job.status !== 200 && job.status !== 404 && job.status !== 400) {
                finish(key, "offline", []);
                return;
            }
            let answer = [];
            try {
                answer = job.status === 200 ? [].concat(JSON.parse(job.responseText)) : [];
            } catch (error) {}
            const off = song => length > 0 ? Math.abs(song.duration - length) : 0;
            const near = answer.slice().sort((a, b) => off(a) - off(b));
            // Times only fit a recording of the same length.
            const best = near.find(s => s.syncedLyrics && off(s) <= 3);
            const plain = near.find(s => s.plainLyrics);
            const words = best ? parse(best.syncedLyrics) : [];
            if (words.length > 0)
                finish(key, "ready", words);
            else if (plain)
                finish(key, "ready", plain.plainLyrics.trim().split("\n").map(t => ({ at: -1, text: t.trim() })));
            else if (near.length > 0 && near[0].instrumental && off(near[0]) <= 3)
                finish(key, "instrumental", []);
            else
                ask(key, ways.slice(1), length);
        };
        job.open("GET", "https://lrclib.net/api/" + ways[0]);
        job.send();
    }

    function look(): void {
        if (viewers === 0 || track === shown)
            return;
        request = null;
        shown = track;
        lines = [];
        status = "";
        if (!track)
            return;
        if (known[track]) {
            finish(track, known[track].status, known[track].lines);
            return;
        }
        const [title, artist, length] = JSON.parse(track);
        const part = (name, value) => `${name}=${encodeURIComponent(value)}`;
        const search = (by, song) => `search?${part("track_name", song)}&${part("artist_name", by)}`;
        const song = tidy(title), by = tidy(artist);
        const ways = [];
        if (by && length > 0)
            ways.push(`get?${part("track_name", song)}&${part("artist_name", by)}&duration=${length}`);
        if (by)
            ways.push(search(by, song));
        const cut = song.match(/^(.+?)\s+[-–—]\s+(.+)$/); // "Artist - Song"
        if (cut)
            ways.push(search(cut[1], cut[2]));
        status = "loading";
        ask(track, ways, length);
    }

    onTrackChanged: later.restart()
    onViewersChanged: later.restart()

    // Players change the title, the artist and the length one after the other.
    Timer {
        id: later

        interval: 300
        onTriggered: root.look()
    }
}
