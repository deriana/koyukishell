import QtQuick
import QtQuick.Effects

// The login screen, for SDDM. Installed by "koyuki login on", which adds Cut.qml,
// Icon.qml, the picture and theme.conf.
Rectangle {
    id: root

    readonly property bool blurred: config.blur === "1" // as the lock screen has it
    readonly property bool preview: config.preview === "1" // shows everything, does nothing
    readonly property var user: users.count > 0 ? users.itemAt(userIndex) : null
    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property bool leaving: false
    property bool listing: false // the sessions
    property string note: ""

    function submit(): void {
        if (busy || !user)
            return;
        note = "";
        if (preview) {
            refuse();
            return;
        }
        busy = true;
        sddm.login(user.name, password.text, sessionIndex);
    }
    function refuse(): void {
        busy = false;
        note = preview ? "Only a preview" : "Wrong password";
        password.text = "";
        password.forceActiveFocus();
        no.restart();
    }

    width: 1920
    height: 1080
    color: Theme.base
    onHeightChanged: Theme.scale = Math.max(0.8, height / 1080)

    Connections {
        target: sddm
        function onLoginFailed(): void {
            root.refuse();
        }
        function onLoginSucceeded(): void {
            root.leaving = true;
        }
    }

    // The models only hand their rows to delegates.
    Repeater {
        id: users

        model: userModel
        Item {
            required property string name
            required property string realName
            required property string icon
        }
    }
    Repeater {
        id: sessions

        model: sessionModel
        Item {
            required property string name
            // "Hyprland (uwsm-managed)" is too long for the card.
            readonly property string shown: name.replace(/\s*\((.+?)(-managed)?\)$/, " $1")
        }
    }
    Timer {
        id: clock

        property date now: new Date()

        interval: 1000
        repeat: true
        running: true
        onTriggered: now = new Date()
    }

    component Words: Text {
        property real size: 17

        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.px(size)
        font.weight: Font.Bold
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
    }

    component Press: MouseArea {
        activeFocusOnTab: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Keys.onReturnPressed: clicked(null)
        Keys.onEnterPressed: clicked(null)
        Keys.onSpacePressed: clicked(null)
    }

    Item {
        id: scene

        anchors.fill: parent
        visible: !root.blurred

        Image {
            anchors.fill: parent
            source: config.picture ? Qt.resolvedUrl(config.picture) : ""
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: config.pictureTop === "1" ? Image.AlignTop : Image.AlignVCenter
            sourceSize.width: width * Screen.devicePixelRatio
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 260
                }
            }
        }
        MovingPicture {
            anchors.fill: parent
            source: config.video ? Qt.resolvedUrl(config.video) : ""
            playing: !root.leaving
        }
    }
    MultiEffect {
        anchors.fill: scene
        source: scene
        visible: root.blurred
        blurEnabled: true
        blur: 0.8
        blurMax: 48
        autoPaddingEnabled: false
    }
    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.listing = false;
            password.forceActiveFocus();
        }
    }

    Item {
        anchors.fill: parent
        // On other screens only the picture.
        visible: typeof primaryScreen === "undefined" || primaryScreen
        opacity: root.leaving ? 0 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }

        // Keeps the white words readable on any picture, and leaves its middle alone.
        Rectangle {
            anchors.fill: parent
            visible: root.blurred
            color: Qt.alpha(config.shade || "#000000", 0.34)
        }
        Rectangle {
            anchors.fill: parent
            visible: !root.blurred
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.rgba(0, 0, 0, 0.52)
                }
                GradientStop {
                    position: 0.34
                    color: Qt.rgba(0, 0, 0, 0.12)
                }
                GradientStop {
                    position: 0.52
                    color: Qt.rgba(0, 0, 0, 0.06)
                }
                GradientStop {
                    position: 1
                    color: Qt.rgba(0, 0, 0, 0.62)
                }
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.px(64)
            spacing: -Theme.px(6)

            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                text: config.clock === "h:mm" ? Qt.formatTime(clock.now, "h:mm AP").split(" ")[0] : Qt.formatTime(clock.now, config.clock || "HH:mm")
                size: ({ small: 78, medium: 100 })[config.size] ?? 124
                font.letterSpacing: -Theme.px(4)
                color: "#ffffff"
            }
            Words {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: config.date !== "0"
                text: clock.now.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM")
                size: 21
                color: "#ffffff"
            }
        }

        Column {
            id: middle

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.px(84)
            width: Theme.px(340)

            Item {
                id: portrait

                // The one copied along, which SDDM could not read in a closed home folder.
                readonly property string own: config.avatar && root.user?.name === config.avatarOf ? Qt.resolvedUrl(config.avatar) : root.user?.icon ?? ""

                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.px(124)
                height: width

                Rectangle {
                    id: shape

                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.field
                    layer.enabled: true

                    Words {
                        anchors.centerIn: parent
                        text: (root.user?.name ?? "").slice(0, 1).toUpperCase()
                        size: 48
                        color: Theme.accent
                    }
                }
                Image {
                    id: face

                    anchors.fill: parent
                    source: portrait.own
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: width * Screen.devicePixelRatio * 2
                    mipmap: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: face
                    visible: face.status === Image.Ready
                    maskEnabled: true
                    maskSource: shape
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -Theme.px(2)
                    radius: width / 2
                    color: "transparent"
                    border.width: Theme.px(3)
                    border.color: Theme.accent
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: Theme.px(14)
                bottomPadding: Theme.px(16)
                spacing: Theme.px(14)

                component Turn: Press {
                    property int by: 1

                    anchors.verticalCenter: who.verticalCenter
                    visible: users.count > 1
                    width: Theme.px(30)
                    height: Theme.px(30)
                    onClicked: {
                        root.userIndex = (root.userIndex + by + users.count) % users.count;
                        root.note = "";
                        password.text = "";
                        password.forceActiveFocus();
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: parent.by > 0 ? "right" : "left"
                        size: 22
                        color: parent.containsMouse || parent.activeFocus ? Theme.accent : "#ffffff"
                    }
                }

                Turn {
                    by: -1
                }
                Words {
                    id: who

                    width: Math.min(implicitWidth, Theme.px(250))
                    text: root.user?.name ?? ""
                    size: 24
                    color: "#ffffff"
                    elide: Text.ElideRight
                }
                Turn {}
            }

            Rectangle {
                id: box

                property real shake: 0

                x: (parent.width - width) / 2 + shake
                width: Theme.px(320)
                height: Theme.px(54)
                radius: Theme.radius(27)
                color: Theme.solid
                border.width: Theme.px(2)
                border.color: root.note ? Theme.alert : password.activeFocus ? Theme.accent : Theme.solid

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
                    id: password

                    anchors.left: parent.left
                    anchors.leftMargin: Theme.px(22)
                    anchors.right: go.left
                    anchors.rightMargin: Theme.px(8)
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    focus: true
                    activeFocusOnTab: true
                    readOnly: root.busy
                    color: Theme.text
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: Theme.px(17)
                    font.weight: Font.Bold
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    onTextEdited: root.note = ""
                    onAccepted: root.submit()
                    Keys.onEscapePressed: text = ""
                    Component.onCompleted: forceActiveFocus()

                    Words {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: password.text === ""
                        text: root.busy ? "Checking" : root.note || "Password"
                        color: root.note ? Theme.alert : Theme.sub
                    }
                }
                Cut {
                    id: go

                    anchors.right: parent.right
                    anchors.rightMargin: Theme.px(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.px(48)
                    height: Theme.px(42)
                    round: 21
                    tight: 6
                    color: enter.containsMouse || enter.activeFocus ? Qt.tint(Theme.accent, Theme.tint(0.3)) : Theme.accent
                    opacity: root.busy ? 0.5 : 1

                    Icon {
                        anchors.centerIn: parent
                        name: "arrow"
                        size: 20
                        weight: 2.4
                        color: Theme.ink
                    }
                    Press {
                        id: enter

                        anchors.fill: parent
                        onClicked: root.submit()
                    }
                }
            }
        }
        // Below the field, so that nothing moves when it comes.
        Words {
            anchors.horizontalCenter: parent.horizontalCenter
            y: middle.y + middle.height + Theme.px(12)
            visible: keyboard.capsLock
            text: "Caps Lock is on"
            size: 15
            color: "#ffffff"
        }

        // The session, for who has more than one.
        Rectangle {
            id: session

            anchors.left: parent.left
            anchors.leftMargin: Theme.px(36)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.px(36)
            visible: sessions.count > 1
            width: chosen.implicitWidth + Theme.px(36)
            height: Theme.px(46)
            radius: Theme.radius(23)
            color: Qt.rgba(0, 0, 0, picker.containsMouse || picker.activeFocus || root.listing ? 0.46 : 0.28)

            Row {
                id: chosen

                anchors.centerIn: parent
                spacing: Theme.px(10)

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "display"
                    size: 18
                    color: "#ffffff"
                }
                Words {
                    text: sessions.count > 0 ? sessions.itemAt(root.sessionIndex)?.shown ?? "" : ""
                    size: 15
                    color: "#ffffff"
                }
            }
            Press {
                id: picker

                anchors.fill: parent
                onClicked: root.listing = !root.listing
                Keys.onEscapePressed: root.listing = false
            }
        }
        Rectangle {
            visible: opacity > 0
            opacity: root.listing ? 1 : 0
            x: session.x
            y: session.y - height - Theme.px(8)
            width: Theme.px(260)
            height: rows.implicitHeight + Theme.px(8)
            radius: Theme.radius(18)
            color: Theme.solid

            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }

            Column {
                id: rows

                x: Theme.px(4)
                y: x
                width: parent.width - x * 2

                Repeater {
                    model: sessions.count

                    Cut {
                        id: choice

                        required property int index
                        readonly property bool on: index === root.sessionIndex

                        width: rows.width
                        height: Theme.px(40)
                        round: 14
                        tight: 5
                        color: on ? Theme.accent : Theme.tint(area.containsMouse || area.activeFocus ? 0.1 : 0)

                        Words {
                            x: Theme.px(14)
                            height: parent.height
                            width: parent.width - x * 2
                            text: sessions.itemAt(choice.index)?.shown ?? ""
                            size: 15
                            color: choice.on ? Theme.ink : Theme.text
                            elide: Text.ElideRight
                        }
                        Press {
                            id: area

                            anchors.fill: parent
                            enabled: root.listing
                            onClicked: {
                                root.sessionIndex = choice.index;
                                root.listing = false;
                                password.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }

        // Only signs, which say what they are when pointed at.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.px(36)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.px(36)
            spacing: Theme.px(10)

            component End: Rectangle {
                id: end

                required property string icon
                required property string name
                readonly property bool lit: touch.containsMouse || touch.activeFocus

                signal chosen

                width: Theme.px(46) + (lit ? word.implicitWidth + Theme.px(12) : 0)
                height: Theme.px(46)
                radius: Theme.radius(23)
                color: Qt.rgba(0, 0, 0, lit ? 0.46 : 0.28)
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }

                Icon {
                    x: Theme.px(13)
                    anchors.verticalCenter: parent.verticalCenter
                    name: end.icon
                    size: 20
                    color: "#ffffff"
                }
                Words {
                    id: word

                    x: Theme.px(42)
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: end.lit ? 1 : 0
                    text: end.name
                    size: 15
                    color: "#ffffff"

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 120
                        }
                    }
                }
                Press {
                    id: touch

                    anchors.fill: parent
                    onClicked: if (!root.preview)
                        end.chosen()
                }
            }

            End {
                visible: root.preview || sddm.canSuspend
                icon: "moon"
                name: "Sleep"
                onChosen: sddm.suspend()
            }
            End {
                visible: root.preview || sddm.canReboot
                icon: "restart"
                name: "Restart"
                onChosen: sddm.reboot()
            }
            End {
                visible: root.preview || sddm.canPowerOff
                icon: "shutdown"
                name: "Shut down"
                onChosen: sddm.powerOff()
            }
        }
    }
}
