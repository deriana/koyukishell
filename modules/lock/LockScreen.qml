import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

WlSessionLock {
    id: lock

    onSecureChanged: Lock.secure = secure

    // Turned down while a crashed shell still holds the screen, and nothing says so.
    // The screen stays locked meanwhile, so let go of the request and ask again. A
    // good one can take five seconds when a screen is not being drawn.
    readonly property Timer ask: Timer {
        property int waited: 0

        interval: 700
        repeat: true
        triggeredOnStart: true
        running: Lock.locked && !lock.secure
        onRunningChanged: waited = 0
        onTriggered: {
            if (lock.locked && ++waited > 10) {
                waited = 0;
                lock.locked = false;
            }
            if (!lock.locked)
                lock.locked = true;
        }
    }
    readonly property Connections release: Connections {
        target: Lock
        function onLockedChanged(): void {
            if (!Lock.locked)
                lock.locked = false;
        }
    }

    WlSessionLockSurface {
        id: surface

        // These pictures have quiet sky at the top; others get a veil.
        readonly property bool open: ["stairs", "sea-at-dusk", "autumn-field"].includes(Wallpapers.locked)

        readonly property bool middle: Config.lock.place !== "left"

        color: Theme.base

        Item {
            id: picture

            anchors.fill: parent
            visible: !Config.lock.blur

            Image {
                anchors.fill: parent
                source: Wallpapers.lockSource
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: source.toString().endsWith("/stairs.png") ? Image.AlignTop : Image.AlignVCenter
                sourceSize.width: surface.width * Screen.devicePixelRatio
            }
            MovingPicture {
                anchors.fill: parent
                source: Wallpapers.lockVideo
                playing: Lock.locked && !Idle.dark && (Config.theme.motionOnBattery || Wallpapers.awake)
            }
        }
        MultiEffect {
            anchors.fill: picture
            source: picture
            visible: Config.lock.blur
            blurEnabled: true
            blur: 0.8
            blurMax: 48
            autoPaddingEnabled: false
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.shade, surface.open ? 0.08 : 0.34)
            opacity: column.opacity
        }
        MouseArea {
            anchors.fill: parent
            onClicked: input.forceActiveFocus()
        }

        SystemClock {
            id: clock

            precision: Config.bar.clock === "seconds" ? SystemClock.Seconds : SystemClock.Minutes
        }

        Column {
            id: column

            property real reveal: 0

            x: surface.middle ? (surface.width - width) / 2 : Theme.px(160)
            y: Theme.px(surface.middle ? 44 : 96) - Theme.px(14) * (1 - opacity)
            width: Theme.px(340)
            opacity: Lock.leaving ? 0 : reveal
            Component.onCompleted: {
                reveal = 1;
                input.forceActiveFocus();
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.quick
                    easing.type: Easing.OutCubic
                }
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, ({ "12h": "h:mm", seconds: "HH:mm:ss" })[Config.bar.clock] ?? "HH:mm")
                size: ({ small: 72, medium: 94 })[Config.lock.size] ?? 116
                font.letterSpacing: -Theme.px(4)
                color: "#ffffff"
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Config.lock.date
                text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM")
                size: 20
                color: "#ffffff"
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Config.weather.lock && Weather.ready
                topPadding: Theme.px(6)
                spacing: Theme.px(8)

                Icon {
                    anchors.verticalCenter: words.verticalCenter
                    name: Weather.icon
                    size: 20
                    color: "#ffffff"
                }
                Label {
                    id: words

                    text: `${Weather.temperature} ${Weather.summary}`
                    size: 17
                    color: "#ffffff"
                }
            }
            Item {
                width: 1
                height: Theme.px(22)
            }

            Rectangle {
                id: box

                property real shake: 0
                property bool plain: false // what is typed can be read
                property bool caps: false // Caps Lock is on, as far as the last letter tells

                x: (parent.width - width) / 2 + shake
                width: Theme.px(300)
                height: Theme.px(52)
                radius: Theme.radius(26)
                color: Theme.solid
                border.width: Theme.px(2)
                border.color: Lock.wrong ? Theme.alert : input.activeFocus ? Theme.accent : Theme.solid

                Connections {
                    target: Lock
                    function onMissesChanged(): void {
                        input.text = "";
                        box.plain = false;
                        no.restart();
                    }
                }
                SequentialAnimation {
                    id: no

                    loops: 2
                    NumberAnimation {
                        target: box
                        property: "shake"
                        to: -Theme.px(7)
                        duration: 60
                    }
                    NumberAnimation {
                        target: box
                        property: "shake"
                        to: Theme.px(7)
                        duration: 90
                    }
                    NumberAnimation {
                        target: box
                        property: "shake"
                        to: 0
                        duration: 60
                    }
                }

                TextInput {
                    id: input

                    anchors.left: parent.left
                    anchors.leftMargin: Theme.px(20)
                    anchors.right: eye.left
                    anchors.rightMargin: Theme.px(4)
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    focus: true
                    readOnly: Lock.checking || Lock.leaving
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: Theme.px(17)
                    font.weight: Font.Bold
                    echoMode: box.plain ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    onTextEdited: Lock.wrong = false
                    onAccepted: {
                        box.plain = false;
                        Lock.submit(text);
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            text = "";
                            event.accepted = true;
                        } else if (event.key === Qt.Key_CapsLock) {
                            box.caps = false; // the next letter tells
                        } else if (event.text.length === 1 && event.text.toLowerCase() !== event.text.toUpperCase()) {
                            box.caps = (event.text === event.text.toUpperCase()) !== Boolean(event.modifiers & Qt.ShiftModifier);
                        }
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: Lock.checking ? "Checking" : Lock.wrong ? "Wrong password" : "Password"
                        size: 17
                        color: Lock.wrong ? Theme.alert : Theme.dim
                    }
                }
                IconButton {
                    id: eye

                    anchors.right: go.left
                    anchors.rightMargin: Theme.px(4)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text !== "" && !Lock.checking && !Lock.leaving
                    side: 34
                    icon: "eye"
                    iconSize: 18
                    iconColor: Theme.sub
                    slashed: !box.plain
                    onClicked: {
                        box.plain = !box.plain;
                        input.forceActiveFocus();
                    }
                }
                Cut {
                    id: go

                    anchors.right: parent.right
                    anchors.rightMargin: Theme.px(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.px(46)
                    height: Theme.px(40)
                    round: 21
                    tight: 6
                    color: Theme.accent
                    opacity: Lock.checking ? 0.5 : 1

                    Icon {
                        anchors.centerIn: parent
                        name: "arrow"
                        size: 20
                        weight: 2.4
                        color: Theme.ink
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            box.plain = false;
                            Lock.submit(input.text);
                            input.forceActiveFocus();
                        }
                    }
                }
            }
            Label {
                x: (parent.width - width) / 2
                topPadding: Theme.px(12)
                width: Math.min(implicitWidth, Theme.px(420))
                visible: text !== ""
                text: (box.caps ? "Caps Lock is on" : Lock.note) || (Lock.finger ? "or touch the fingerprint reader" : "")
                size: 14
                color: "#ffffff"
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Column {
            x: surface.middle ? (surface.width - width) / 2 : column.x + (column.width - width) / 2
            y: surface.height - height - Theme.px(44) + Theme.px(14) * (1 - column.opacity)
            width: Theme.px(460)
            opacity: column.opacity
            spacing: Theme.px(10)

            LockNotes {
                width: parent.width
                room: surface.height - Theme.px(44 + 20) - column.y - column.height - (music.active ? music.height : 0)
            }
            Loader {
                id: music

                width: parent.width
                active: Config.lock.music && (Players.active?.trackTitle ?? "") !== ""
                visible: active
                source: "LockMusic.qml"
            }
        }
    }
}
