import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.components
import "../../config/palette.js" as Palette

// Where the colours come from: the picture, one of the four, or one of your own.
ColumnLayout {
    id: root

    readonly property bool own: Config.theme.palette === "Custom"
    // Kept here because a grey has no hue of its own to remember.
    property real hue: 0
    property real strength: 0
    property real lightness: 0.8
    readonly property real most: 0.16
    readonly property list<color> hues: Array.from({ length: 19 }, (_, i) => Palette.hexOf(Theme.dark ? 0.8 : 0.52, Theme.dark ? 0.12 : 0.13, i * 20))

    function read(hex: string): void {
        const colour = Palette.lchOf(hex);
        lightness = colour.l;
        strength = Math.min(1, colour.c / most);
        if (colour.c > 0)
            hue = colour.h;
    }

    function pick(name: string): void {
        if (name === "Custom" && !own)
            read(Config.theme.custom);
        Config.theme.palette = name;
        later.restart();
    }

    function set(hex: string): void {
        Config.theme.custom = hex;
        code.text = hex;
        later.restart();
    }

    function mixed(): void {
        set(Palette.hexOf(lightness, strength * most, hue));
    }

    spacing: Theme.px(14)
    Component.onCompleted: read(Config.theme.custom)

    // Dragging changes the colour many times a second; the file needs it once.
    Timer {
        id: later

        interval: 400
        onTriggered: Config.save()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.px(12)

        Repeater {
            model: ["Auto", "Sky", "Moss", "Plum", "Amber", "Custom"]

            Item {
                id: choice

                required property string modelData
                readonly property bool on: Config.theme.palette === modelData
                readonly property var palette: modelData === "Auto" && Theme.trialPalette ? Theme.trialPalette : Theme.paletteFor(modelData === "Auto" ? Theme.wallpaperPalettes[Config.theme.wallpaper] ?? "Matched" : modelData, Theme.dark)

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.px(77)

                Rectangle {
                    id: frame

                    width: parent.width
                    height: Theme.px(50)
                    radius: Theme.radius(16)
                    bottomLeftRadius: Theme.radius(6)
                    color: "transparent"
                    border.width: Theme.px(3)
                    border.color: choice.on ? Theme.accent : area.containsMouse ? Theme.tint(0.3) : "transparent"

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: Theme.px(6)
                        radius: Theme.radius(10)
                        bottomLeftRadius: Theme.radius(3)

                        Row {
                            anchors.fill: parent

                            Repeater {
                                model: choice.modelData === "Custom" ? root.hues : [choice.palette.base, choice.palette.accent, choice.palette.alert]

                                Rectangle {
                                    required property color modelData

                                    width: parent.width / (choice.modelData === "Custom" ? root.hues.length : 3)
                                    height: parent.height
                                    color: modelData
                                }
                            }
                        }
                    }
                }
                Label {
                    anchors.top: frame.bottom
                    anchors.topMargin: Theme.px(6)
                    x: Theme.px(6)
                    text: choice.modelData
                    size: 14
                }
                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(choice.modelData)
                }
            }
        }
    }

    RowLayout {
        visible: root.own
        Layout.fillWidth: true
        spacing: Theme.px(28)

        ColumnLayout {
            Layout.preferredWidth: Theme.px(196)
            Layout.fillWidth: false
            Layout.alignment: Qt.AlignTop
            spacing: Theme.px(6)

            InputField {
                id: code

                Layout.fillWidth: true
                implicitHeight: Theme.px(48)
                size: 17
                text: Config.theme.custom
                placeholder: "#b3bee2"
                onEdited: {
                    const hex = Palette.readHex(text);
                    if (hex && text.trim().length > 5) {
                        root.read(hex);
                        Config.theme.custom = hex;
                        later.restart();
                    }
                }
            }
            Label {
                Layout.leftMargin: Theme.px(2)
                visible: code.text !== "" && !Palette.readHex(code.text)
                text: "Not a colour code"
                size: 14
                color: Theme.sub
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Strip {
                Layout.fillWidth: true
                colours: root.hues
                value: root.hue / 360
                onMoved: value => {
                    root.hue = Math.min(359, value * 360);
                    root.strength = Math.max(root.strength, 0.03 / root.most);
                    root.mixed();
                }
            }
            Strip {
                Layout.fillWidth: true
                colours: [0, 0.25, 0.5, 0.75, 1].map(x => Palette.hexOf(Theme.dark ? Math.min(root.lightness, 0.85) : 0.52, root.most * x, root.hue))
                value: root.strength
                onMoved: value => {
                    root.strength = value;
                    root.mixed();
                }
            }
        }
    }
}
