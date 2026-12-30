import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

// The login screen, for SDDM. Installed by "koyuki login on", which adds Cut.qml,
// Icon.qml, the picture and theme.conf.
Rectangle {
    id: root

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

        Rectangle {
            x: Theme.px(96)
            y: Theme.px(40)
            width: when.implicitWidth + Theme.px(40)
            height: Theme.px(44)
            radius: Theme.radius(22)
            color: Theme.solid

            Row {
                id: when

                anchors.centerIn: parent
                spacing: Theme.px(14)

                Words {
                    text: config.clock === "h:mm" ? Qt.formatTime(clock.now, "h:mm AP").split(" ")[0] : Qt.formatTime(clock.now, config.clock || "HH:mm")
                    size: 18
                }
                Words {
                    text: clock.now.toLocaleDateString(Qt.locale("en_US"), "dddd d MMMM")
                    size: 18
                    color: Theme.sub
                }
            }
        }

        Rectangle {
            id: card

            property real shake: 0

            x: Theme.px(96) + shake
            y: Math.round((parent.height - height) / 2)
            width: Theme.px(420)
            height: inside.implicitHeight + Theme.px(72)
            radius: Theme.radius(34)
            color: Theme.solid

            SequentialAnimation {
                id: no

                loops: 2
                NumberAnimation {
                    target: card
                    property: "shake"
                    to: -Theme.px(7)
                    duration: 60
                }
                NumberAnimation {
                    target: card
                    property: "shake"
                    to: Theme.px(7)
                    duration: 90
                }
                NumberAnimation {
                    target: card
                    property: "shake"
                    to: 0
                    duration: 60
                }
            }

            ColumnLayout {
                id: inside

                x: Theme.px(32)
                y: Theme.px(40)
                width: parent.width - x * 2
                spacing: 0

                Item {
                    id: portrait

                    // The one copied along, which SDDM could not read in a closed home folder.
                    readonly property string own: config.avatar && root.user?.name === config.avatarOf ? Qt.resolvedUrl(config.avatar) : root.user?.icon ?? ""

                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: Theme.px(148)
                    implicitHeight: implicitWidth

                    Rectangle {
                        id: shape

                        anchors.fill: parent
                        radius: Theme.radius(52)
                        bottomLeftRadius: Theme.radius(16)
                        color: Theme.field
                        layer.enabled: true

                        Words {
                            anchors.centerIn: parent
                            text: (root.user?.name ?? "").slice(0, 1).toUpperCase()
                            size: 56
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
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.px(18)
                    Layout.bottomMargin: Theme.px(22)
                    spacing: Theme.px(14)

                    component Turn: Press {
                        property int by: 1

                        visible: users.count > 1
                        implicitWidth: Theme.px(30)
                        implicitHeight: Theme.px(30)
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
                            color: parent.containsMouse || parent.activeFocus ? Theme.accent : Theme.sub
                        }
                    }

                    Turn {
                        by: -1
                    }
                    Words {
                        Layout.maximumWidth: Theme.px(270)
                        text: root.user?.name ?? ""
                        size: 28
                        elide: Text.ElideRight
                    }
                    Turn {}
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(56)
                    radius: Theme.radius(20)
                    color: Theme.field
                    border.width: Theme.px(2)
                    border.color: root.note ? Theme.alert : password.activeFocus ? Theme.accent : Theme.field

                    TextInput {
                        id: password

                        anchors.left: parent.left
                        anchors.leftMargin: Theme.px(20)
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
                        anchors.rightMargin: Theme.px(7)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.px(50)
                        height: Theme.px(42)
                        round: 15
                        tight: 5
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
                Words {
                    Layout.topMargin: Theme.px(8)
                    Layout.leftMargin: Theme.px(20)
                    visible: keyboard.capsLock
                    text: "Caps Lock is on"
                    size: 14
                    color: Theme.alert
                }

                RowLayout {
                    id: sessionRow

                    Layout.fillWidth: true
                    Layout.topMargin: Theme.px(24)

                    Words {
                        Layout.fillWidth: true
                        text: "Session"
                        size: 16
                        color: Theme.sub
                    }
                    Rectangle {
                        implicitWidth: chosen.implicitWidth + Theme.px(32)
                        implicitHeight: Theme.px(44)
                        radius: Theme.radius(15)
                        color: Theme.field

                        Row {
                            id: chosen

                            anchors.centerIn: parent
                            spacing: Theme.px(8)

                            Words {
                                text: sessions.count > 0 ? sessions.itemAt(root.sessionIndex)?.shown ?? "" : ""
                                size: 15
                                color: picker.containsMouse || picker.activeFocus ? Theme.accent : Theme.text
                            }
                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: sessions.count > 1
                                name: "down"
                                size: 16
                                rotation: root.listing ? 0 : 180
                                color: Theme.sub
                            }
                        }
                        Press {
                            id: picker

                            anchors.fill: parent
                            enabled: sessions.count > 1
                            onClicked: root.listing = !root.listing
                            Keys.onEscapePressed: root.listing = false
                        }
                    }
                }
            }

            Rectangle {
                id: menu

                visible: opacity > 0
                opacity: root.listing ? 1 : 0
                x: card.width - width - Theme.px(32)
                y: inside.y + sessionRow.y - height - Theme.px(6)
                width: Theme.px(260)
                height: rows.implicitHeight + Theme.px(8)
                radius: Theme.radius(18)
                color: Theme.field
                border.width: 1
                border.color: Theme.tint(0.16)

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
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: Theme.px(40)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.px(40)
            width: ends.width + Theme.px(12)
            height: Theme.px(58)
            visible: ends.width > 0
            radius: Theme.radius(24)
            color: Theme.solid

            component End: Rectangle {
                id: end

                required property string icon
                required property string name
                property color ink: Theme.text

                signal chosen

                width: line.implicitWidth + Theme.px(32)
                height: Theme.px(46)
                radius: Theme.radius(18)
                color: Qt.alpha(ink, touch.containsMouse || touch.activeFocus ? 0.14 : 0)

                Row {
                    id: line

                    anchors.centerIn: parent
                    spacing: Theme.px(12)

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: end.icon
                        size: 20
                        color: end.ink
                    }
                    Words {
                        text: end.name
                        size: 16
                        color: end.ink
                    }
                }
                Press {
                    id: touch

                    anchors.fill: parent
                    onClicked: if (!root.preview)
                        end.chosen()
                }
            }

            Row {
                id: ends

                anchors.centerIn: parent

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
                    ink: Theme.alert
                    onChosen: sddm.powerOff()
                }
            }
        }
    }
}
