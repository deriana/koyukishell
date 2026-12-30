pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Searches wallhaven.cc, which needs no account for safe pictures. Nothing is
// sent until something is typed, and then only the words.
Singleton {
    id: root

    property string query: ""
    property list<var> pictures: []
    property int total: 0
    property bool loading: false
    property bool failed: false
    property string busy: "" // the picture being fetched
    property string problem: ""
    property int page: 0
    property int pages: 0
    property var request: null

    function search(text: string): void {
        const wanted = text.trim();
        problem = "";
        if (wanted === query && !failed)
            return;
        request?.abort();
        query = wanted;
        pictures = [];
        total = page = pages = 0;
        failed = false;
        loading = wanted.length > 1;
        if (loading)
            pause.restart();
        else
            pause.stop();
    }

    function more(): void {
        if (!loading && !failed && page > 0 && page < pages)
            load(page + 1);
    }

    function load(number: int): void {
        const asked = query, job = new XMLHttpRequest();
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
            if (!answer || asked !== query)
                return;
            page = number;
            pages = answer.meta.last_page;
            total = answer.meta.total;
            // Pages shift while people upload, so the same picture can come twice.
            const known = new Set(pictures.map(p => p.key));
            pictures = [...pictures, ...answer.data.filter(d => !known.has(d.id)).map(d => ({ key: d.id, name: d.resolution.replace("x", " × "), thumb: d.thumbs.small, tone: d.colors[0] ?? "", path: d.path }))];
        };
        job.open("GET", `https://wallhaven.cc/api/v1/search?q=${encodeURIComponent(asked)}&categories=110&purity=100&sorting=relevance&atleast=1920x1080&ratios=landscape&page=${number}`);
        job.send();
    }

    // Saves a picture beside the others, then puts it up.
    function fetch(picture: var): void {
        if (busy || !/^https:\/\/w\.wallhaven\.cc\/full\/[\w/-]+\.(jpg|jpeg|png|webp)$/.test(picture.path))
            return;
        busy = picture.id;
        problem = "";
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

        onExited: code => {
            root.busy = "";
            if (code === 0) {
                Wallpapers.refresh();
                Wallpapers.apply(target);
            } else {
                root.problem = "Could not download that one";
            }
        }
    }
}
