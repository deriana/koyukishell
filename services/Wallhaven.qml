pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Searches wallhaven.cc, which needs no account for safe pictures. Nothing is
// sent until something is typed, or a look around is asked for, and then only the words.
Singleton {
    id: root

    property string query: ""
    property bool browsing: false // without words, through everything there is
    readonly property bool wants: query.length > 1 || browsing && query === ""
    property string seed: "" // keeps the pages of a random order apart
    property list<var> pictures: []
    property int total: 0
    property bool loading: false
    property bool failed: false
    property string busy: "" // the picture being fetched
    property string problem: ""
    property int page: 0
    property int pages: 0
    property var request: null
    property real tried: 0
    // By relevance alone, little-liked pictures come first, so that is not the default.
    // Without words nothing is relevant, but chance is.
    readonly property list<var> sorts: [{ id: "favorites", name: "Popular" }, { id: "toplist", name: "Top this year" }, { id: "date_added", name: "New" }, browsing && query === "" ? { id: "random", name: "Random" } : { id: "relevance", name: "Relevant" }]
    readonly property list<var> kinds: [{ id: "all", name: "All" }, { id: "anime", name: "Anime" }, { id: "general", name: "General" }]
    readonly property list<var> shapes: [{ id: "landscape", name: "Landscape" }, { id: "16x9", name: "16:9" }, { id: "16x10", name: "16:10" }, { id: "21x9", name: "21:9" }, { id: "any", name: "Any" }]
    readonly property list<var> sizes: [{ id: "1920x1080", name: "1080p" }, { id: "2560x1440", name: "1440p" }, { id: "3840x2160", name: "4K" }, { id: "any", name: "Any" }]
    // The only colours it can search by.
    readonly property list<string> colours: ["660000", "990000", "cc0000", "cc3333", "ea4c88", "993399", "663399", "333399", "0066cc", "0099cc", "66cccc", "77cc33", "669900", "336600", "666600", "999900", "cccc33", "ffff00", "ffcc33", "ff9900", "ff6600", "cc6633", "996633", "663300", "000000", "999999", "cccccc", "ffffff", "424153"]
    readonly property bool narrowed: Config.pictures.shape !== "landscape" || Config.pictures.least !== "1920x1080" || Config.pictures.colour !== ""
    readonly property string filters: {
        const kind = ({ anime: "010", general: "100" })[Config.pictures.kind] ?? "110";
        const sort = sorts.some(s => s.id === Config.pictures.sort) ? Config.pictures.sort : "favorites";
        const known = (list, id) => list.some(o => o.id === id) ? id : list[0].id;
        const shape = known(shapes, Config.pictures.shape), least = known(sizes, Config.pictures.least), colour = Config.pictures.colour;
        return `categories=${kind}&purity=100&sorting=${sort}&topRange=1y` + (least === "any" ? "" : `&atleast=${least}`) + (shape === "any" ? "" : `&ratios=${shape}`) + (colours.includes(colour) ? `&colors=${colour}` : "");
    }

    function search(text: string): void {
        const wanted = text.trim();
        problem = "";
        if (wanted === query && !failed)
            return;
        start(wanted);
        if (wants)
            pause.restart();
    }

    // Everything there is, in the chosen order.
    function browse(on: bool): void {
        if (on === browsing)
            return;
        browsing = on;
        problem = "";
        start("");
        if (on)
            load(1);
    }

    function start(wanted: string): void {
        pause.stop();
        request?.abort();
        query = wanted;
        pictures = [];
        total = page = pages = 0;
        failed = false;
        loading = wants;
    }

    function choose(key: string, value: string): void {
        // Asking for chance again shuffles again.
        if (Config.pictures[key] === value && value !== "random")
            return;
        Config.pictures[key] = value;
        again();
    }

    function reset(): void {
        Object.assign(Config.pictures, { shape: "landscape", least: "1920x1080", colour: "" });
        again();
    }

    function again(): void {
        Config.save();
        if (wants) {
            page = pages = 0;
            pictures = [];
            load(1);
        }
    }

    function more(): void {
        // After a failure, scrolling on tries again, but not at once.
        if (!loading && !(failed && Date.now() - tried < 3000) && page > 0 && page < pages)
            load(page + 1);
    }

    function load(number: int): void {
        const asked = query, job = new XMLHttpRequest();
        if (number === 1)
            seed = "";
        request?.abort();
        loading = true;
        request = job;
        job.onreadystatechange = () => {
            if (job.readyState !== XMLHttpRequest.DONE || request !== job)
                return;
            loading = false;
            request = null;
            let answer = null;
            try {
                answer = job.status === 200 ? JSON.parse(job.responseText) : null;
            } catch (error) {}
            failed = !answer;
            tried = Date.now();
            if (!answer || asked !== query)
                return;
            page = number;
            pages = answer.meta.last_page;
            total = answer.meta.total;
            seed = answer.meta.seed ?? "";
            // Pages shift while people upload, so the same picture can come twice.
            const before = number === 1 ? [] : pictures;
            const known = new Set(before.map(p => p.key));
            pictures = [...before, ...answer.data.filter(d => !known.has(d.id)).map(d => ({ key: d.id, name: d.resolution.replace("x", " × "), thumb: d.thumbs.small, tone: d.colors[0] ?? "", path: d.path, bytes: d.file_size }))];
        };
        job.open("GET", `https://wallhaven.cc/api/v1/search?${asked ? `q=${encodeURIComponent(asked)}&` : ""}${filters}&page=${number}${seed ? `&seed=${seed}` : ""}`);
        job.send();
    }

    // Saves a picture beside the others, then puts it up.
    function fetch(picture: var, where = "both"): void {
        if (busy || !/^https:\/\/w\.wallhaven\.cc\/full\/[\w/-]+\.(jpg|jpeg|png|webp)$/.test(picture.path))
            return;
        busy = picture.id;
        problem = "";
        getter.where = where;
        getter.target = `${Wallpapers.folder}/${picture.path.split("/").pop()}`;
        getter.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && curl -fsS --max-time 120 -o "$2.part" "$1" && mv "$2.part" "$2" || { rm -f "$2.part"; exit 1; }', "sh", picture.path, getter.target];
        getter.running = true;
    }

    Timer {
        id: pause

        interval: 500
        onTriggered: root.load(1)
    }

    Process {
        id: getter

        property string target: ""
        property string where: "both"

        onExited: code => {
            root.busy = "";
            if (code === 0) {
                Wallpapers.refresh();
                Wallpapers.apply(target, where);
            } else {
                root.problem = "Could not download that one";
            }
        }
    }
}
