import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import "words.js" as Words

// A time of day: typed, or a quarter of an hour at a time.
RowLayout {
    id: root

    property string label: ""
    property int minutes: 540

    signal picked(minutes: int)

    // "7", "730", "7:30" and "7.30"; -1 for anything else.
    function read(text: string): int {
        const m = text.trim().match(/^(\d{1,2})(?:[:. ]?(\d\d))?$/);
        return m && Number(m[1]) < 24 && Number(m[2] || 0) < 60 ? Number(m[1]) * 60 + Number(m[2] || 0) : -1;
    }
    function by(way: int): void {
        const next = way > 0 ? Math.floor(minutes / 15) * 15 + 15 : Math.ceil(minutes / 15) * 15 - 15;
        picked((next + 1440) % 1440);
        input.text = Words.clock(minutes);
    }

    spacing: Theme.px(4)
    onMinutesChanged: if (!input.activeFocus)
        input.text = Words.clock(minutes)

    Label {
        Layout.fillWidth: true
        text: root.label
        size: 15
    }
    IconButton {
        icon: "minus"
        iconSize: 16
        side: 34
        round: 12
        onClicked: root.by(-1)
    }
    Rectangle {
        implicitWidth: Theme.px(84)
        implicitHeight: Theme.px(36)
        radius: Theme.radius(12)
        color: Theme.field
        border.width: Theme.px(2)
        border.color: !input.activeFocus ? "transparent" : root.read(input.text) < 0 ? Theme.alert : Theme.accent

        TextInput {
            id: input

            anchors.fill: parent
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            text: Words.clock(root.minutes)
            maximumLength: 5
            selectByMouse: true
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.ink
            font.family: Theme.font
            font.pixelSize: Theme.px(16)
            font.weight: Font.Bold
            onTextEdited: {
                const time = root.read(text);
                if (time >= 0)
                    root.picked(time);
            }
            onActiveFocusChanged: {
                if (activeFocus)
                    selectAll();
                else
                    text = Words.clock(root.minutes);
            }
        }
        WheelHandler {
            onWheel: event => root.by(event.angleDelta.y > 0 ? 1 : -1)
        }
    }
    IconButton {
        icon: "plus"
        iconSize: 16
        side: 34
        round: 12
        onClicked: root.by(1)
    }
}
