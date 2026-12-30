pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Who sits here: a name, the picture in ~/.face that other programs use too, and a banner.
Singleton {
    id: root

    property int turn: 0 // goes up with each new picture, as its address stays the same
    readonly property string photo: `${Wallpapers.urlOf(Quickshell.env("HOME") + "/.face")}?${turn}`
    readonly property string name: Config.profile.name || (SystemInfo.facts.who ?? Quickshell.env("USER") ?? "").split("@")[0]
    // An own picture that is gone gives way to the wallpaper.
    readonly property string banner: Config.profile.banner === "none" ? "" : Config.profile.banner === "wallpaper" || broken ? Wallpapers.current : Config.profile.banner
    property bool broken: false
    property bool swappable: false // there is a picture from before
    readonly property bool busy: chooser.running || back.running
    property string said: ""
    property real started: 0 // when the computer did
    readonly property string up: {
        const minutes = started > 0 ? Math.max(0, Math.floor((clock.date.getTime() - started) / 60000)) : 0;
        const days = Math.floor(minutes / 1440), hours = Math.floor(minutes / 60) % 24;
        return days ? `${days} d ${hours} h` : hours ? `${hours} h ${minutes % 60} min` : `${minutes} min`;
    }
    readonly property string kept: `"\${XDG_STATE_HOME:-$HOME/.local/state}/koyuki/face-before"`

    function refresh(): void {
        SystemInfo.refresh();
        look.running = true;
    }
    function choosePhoto(): void {
        // Square and not huge, since the login screen and terminals read it as well.
        choose("photo", "Choose your picture", `
            command -v magick > /dev/null || exit 8
            new=$(mktemp "$HOME/.face.XXXXXX") || exit 1
            magick "$file[0]" -auto-orient -resize 1024x1024^ -gravity center -extent 1024x1024 "png:$new" 2> /dev/null || { rm -f "$new"; exit 1; }
            chmod 644 "$new"
            if [ -e "$HOME/.face" ]; then mkdir -p "$(dirname ${kept})" && cp -L "$HOME/.face" ${kept} || { rm -f "$new"; exit 1; }; fi
            mv "$new" "$HOME/.face"`);
    }
    function chooseBanner(): void {
        choose("banner", "Choose a banner", "");
    }
    function choose(what: string, title: string, then: string): void {
        if (busy)
            return;
        said = "";
        chooser.what = what;
        chooser.command = ["sh", "-c", `command -v zenity > /dev/null || exit 9
            file=$(zenity --file-selection --title="$1" --filename="$(xdg-user-dir PICTURES 2> /dev/null || echo "$HOME")/" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.gif *.PNG *.JPG *.JPEG *.WEBP *.GIF" 2> /dev/null)
            [ -f "$file" ] || exit 0
            ${then}
            printf %s "$file"`, "sh", title];
        chooser.running = true;
    }
    // The one before; once more brings this one back.
    function swapPhoto(): void {
        said = "";
        back.running = true;
    }
    function changed(): void {
        turn++;
        Login.begin(); // it keeps a copy
        look.running = true;
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }
    Connections {
        target: Config.profile
        function onBannerChanged(): void {
            root.broken = false;
        }
    }
    Process {
        id: look

        command: ["sh", "-c", `cut -d. -f1 /proc/uptime; [ -f ${root.kept} ] && echo kept`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [up, kept] = text.trim().split("\n");
                root.started = Date.now() - Number(up) * 1000;
                root.swappable = kept === "kept";
            }
        }
    }
    Process {
        id: chooser

        property string what: ""

        stdout: StdioCollector {
            id: chosen
        }
        onExited: code => {
            if (code === 9)
                root.said = "Needs zenity to choose a file";
            else if (code === 8)
                root.said = "Needs imagemagick to use a picture";
            else if (code !== 0)
                root.said = "Could not read that picture";
            else if (chosen.text && what === "photo")
                root.changed();
            else if (chosen.text) {
                Config.profile.banner = chosen.text;
                Config.save();
            }
        }
    }
    Process {
        id: back

        command: ["sh", "-c", `new=$(mktemp "$HOME/.face.XXXXXX") && cp ${root.kept} "$new" && chmod 644 "$new" && cp -L "$HOME/.face" ${root.kept} && mv "$new" "$HOME/.face"`]
        onExited: code => code === 0 ? root.changed() : root.said = "Could not bring it back"
    }
}
