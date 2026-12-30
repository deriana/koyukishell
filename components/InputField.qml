import QtQuick
import QtQuick.Layouts
import qs.config

// A text field. With "secret" it hides what is typed and offers to show it.
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property string icon: ""
    property real size: 16
    property bool secret: false
    property bool revealed: false
    property bool horizontalKeys: true // left and right move in the text

    signal accepted
    signal acceptedShift // Shift and Enter
    signal sideways(step: int) // left or right, when those are not for the text
    signal edited // typed, not set from code

    function focusField(): void {
        input.forceActiveFocus();
    }

    implicitHeight: Theme.px(42)
    radius: Theme.radius(15)
    color: Theme.field
    border.width: Theme.px(2)
    border.color: input.activeFocus ? Theme.accent : "transparent"

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: root.focusField()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.px(12)
        anchors.rightMargin: Theme.px(4)
        spacing: Theme.px(10)

        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: 18
            weight: 2.2
            color: Theme.sub
        }
        TextInput {
            id: input

            Layout.fillWidth: true
            clip: true
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.ink
            font.family: Theme.font
            font.pixelSize: Theme.px(root.size)
            font.weight: Font.Bold
            echoMode: root.secret && !root.revealed ? TextInput.Password : TextInput.Normal
            inputMethodHints: root.secret ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText : Qt.ImhNone
            onAccepted: root.accepted()
            Keys.onReturnPressed: event => {
                event.accepted = event.modifiers & Qt.ShiftModifier;
                if (event.accepted)
                    root.acceptedShift();
            }
            Keys.onLeftPressed: event => {
                event.accepted = !root.horizontalKeys;
                if (event.accepted)
                    root.sideways(-1);
            }
            Keys.onRightPressed: event => {
                event.accepted = !root.horizontalKeys;
                if (event.accepted)
                    root.sideways(1);
            }
            onTextEdited: root.edited()

            Label {
                visible: input.text === ""
                text: root.placeholder
                size: root.size
                color: Theme.dim
            }
        }
        IconButton {
            visible: root.secret
            icon: "eye"
            slashed: !root.revealed
            iconSize: 18
            iconWeight: 2
            iconColor: Theme.sub
            side: 34
            round: 12
            onClicked: root.revealed = !root.revealed
        }
        IconButton {
            visible: !root.secret && input.text !== ""
            icon: "close"
            iconSize: 16
            iconColor: Theme.sub
            side: 34
            round: 12
            onClicked: input.clear()
        }
    }
}
