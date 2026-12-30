import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// One wallpaper up close, with where it can go.
Item {
    id: root

    property var picture: null
    property bool shown: false
    property string place: "both" // what Enter does, and what the preview shows
    readonly property list<var> places: [{ id: "home", name: "Desktop", icon: "display" }, { id: "lock", name: "Lock screen", icon: "lock" }, { id: "both", name: "Both", icon: "tiles" }]
    readonly property bool online: picture?.id.startsWith("online:") ?? false
    readonly property bool busy: online && Wallhaven.busy === picture.id
    property var facts: ({})

    implicitHeight: side.implicitHeight

    signal chosen(place: string)

    function step(by: int): void {
        const at = places.findIndex(p => p.id === place);
        place = places[Math.max(0, Math.min(places.length - 1, at + by))].id;
    }
    function used(id: string): bool {
        const home = picture?.id === Wallpapers.current;
        const lock = picture?.id === Wallpapers.locked;
        return id === "home" ? home : id === "lock" ? lock : home && lock;
    }
    function weight(bytes: real): string {
        return bytes >= 1e6 ? `${(bytes / 1e6).toFixed(bytes >= 1e7 ? 0 : 1)} MB` : `${Math.round(bytes / 1e3)} KB`;
    }

    onPictureChanged: {
        // "online" may still be about the one before.
        const web = picture?.id.startsWith("online:") ?? false;
        facts = web ? { size: picture.name, bytes: picture.bytes ?? 0 } : {};
        const path = web ? "" : Wallpapers.pathOf(picture?.id ?? "");
        if (path) {
            look.running = false;
            look.command = ["sh", "-c", 'stat -Lc "bytes=%s" "$1"; ffprobe -v error -select_streams v:0 -show_entries stream=width,height:format=duration -of default=nw=1 "$1" 2>/dev/null', "sh", path];
            look.running = true;
        }
    }

    Process {
        id: look

        stdout: StdioCollector {
            onStreamFinished: {
                const now = {};
                for (const line of text.split("\n")) {
                    const [name, value] = line.split("=");
                    now[name] = Number(value);
                }
                root.facts = { size: now.width ? `${now.width} × ${now.height}` : "", bytes: now.bytes, seconds: root.picture?.moving ? now.duration : 0 };
            }
        }
    }

    component Fact: RowLayout {
        id: fact

        required property string name
        property string value: ""

        opacity: value !== "" ? 1 : 0 // keeps its place, so the panel stays still
        Layout.fillWidth: true

        Label {
            Layout.fillWidth: true
            text: fact.name
            size: 14
            color: Theme.sub
        }
        Label {
            text: fact.value
            size: 14
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: Theme.px(20)

        ClippingRectangle {
            id: view

            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(root.height, width * 9 / 16)
            radius: Theme.radius(20)
            bottomLeftRadius: Theme.radius(7)
            color: root.picture?.tone ?? Theme.field

            Image {
                anchors.fill: parent
                source: root.picture?.thumb ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            // The small one is there already; the light says that the sharp one is coming.
            Skeleton {
                anchors.fill: parent
                tone: Theme.tint(0)
                on: sharp.status === Image.Loading
            }
            Image {
                id: sharp

                anchors.fill: parent
                source: !root.picture ? "" : root.online ? root.picture.path : Wallpapers.stillOf(root.picture.id)
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: root.picture?.id === "stairs" ? Image.AlignTop : Image.AlignVCenter
                sourceSize.width: view.width * Screen.devicePixelRatio
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }
            }
            MovingPicture {
                anchors.fill: parent
                source: root.shown && root.picture?.moving ? Wallpapers.sourceOf(root.picture.id) : ""
                playing: root.shown
            }

            // A hint of the bar, or of the lock screen's clock.
            Row {
                x: Theme.px(8)
                y: Theme.px(7)
                width: parent.width - x * 2
                opacity: root.place === "lock" ? 0 : 1
                spacing: (width - Theme.px(48 + 76 + 92)) / 2

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }

                Repeater {
                    model: [48, 76, 92]

                    Rectangle {
                        required property int modelData

                        width: Theme.px(modelData)
                        height: Theme.px(8)
                        radius: Theme.radius(4)
                        color: Theme.bar
                    }
                }
            }
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.shade, 0.34)
                opacity: root.place === "lock" ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.quick
                    }
                }

                Column {
                    x: Theme.px(34)
                    y: Theme.px(24)
                    spacing: Theme.px(4)

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Config.clockText(new Date())
                        size: 30
                        color: "#ffffff"
                    }
                    Rectangle {
                        width: Theme.px(82)
                        height: Theme.px(14)
                        radius: Theme.radius(7)
                        color: Theme.solid
                        border.width: 1
                        border.color: Theme.accent
                    }
                }
            }
            Rectangle {
                anchors.fill: parent
                visible: root.busy
                color: Qt.alpha(Theme.shade, 0.7)

                Label {
                    anchors.centerIn: parent
                    text: "Getting it"
                    color: "#ffffff"
                }
            }
        }

        ColumnLayout {
            id: side

            Layout.preferredWidth: Theme.px(212)
            Layout.maximumWidth: Theme.px(212)
            Layout.fillHeight: true
            spacing: Theme.px(8)

            Fact {
                name: "Kind"
                value: !root.picture ? "" : !root.picture.moving ? "Picture" : /\.gif$/i.test(root.picture.id) ? "GIF" : "Video"
            }
            Fact {
                name: "Size"
                value: root.facts.size ?? ""
            }
            Fact {
                name: "File"
                value: root.facts.bytes > 0 ? root.weight(root.facts.bytes) : ""
            }
            Fact {
                name: "Length"
                value: root.facts.seconds > 0 ? `${root.facts.seconds.toFixed(root.facts.seconds < 10 ? 1 : 0)} s` : ""
            }
            Label {
                Layout.fillWidth: true
                visible: Wallhaven.problem !== "" && root.online
                text: Wallhaven.problem
                size: 14
                color: Theme.alert
                wrapMode: Text.Wrap
            }
            Label {
                Layout.topMargin: Theme.px(8)
                text: "Use it for"
                size: 14
                color: Theme.accent
            }

            Repeater {
                model: root.places

                Cut {
                    id: option

                    required property var modelData
                    readonly property bool on: root.place === modelData.id

                    Layout.fillWidth: true
                    implicitHeight: Theme.px(44)
                    opacity: root.busy ? 0.5 : 1
                    color: on ? Theme.accent : Theme.tint(0.1)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.hover
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.px(14)
                        anchors.rightMargin: Theme.px(14)
                        spacing: Theme.px(10)

                        Icon {
                            name: option.modelData.icon
                            size: 18
                            color: option.on ? Theme.ink : Theme.text
                        }
                        Label {
                            Layout.fillWidth: true
                            text: option.modelData.name
                            color: option.on ? Theme.ink : Theme.text
                        }
                        Label {
                            visible: root.used(option.modelData.id)
                            text: "In use"
                            size: 13
                            color: option.on ? Theme.ink2 : Theme.sub
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.busy
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.place = option.modelData.id
                        onClicked: root.chosen(option.modelData.id)
                    }
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }
}
