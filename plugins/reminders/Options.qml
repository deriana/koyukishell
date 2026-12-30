import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Its part of Settings, Plugins.
ColumnLayout {
    id: root

    required property var plugin
    readonly property var options: plugin.options

    spacing: Theme.px(8)

    component Head: Label {
        Layout.topMargin: Theme.px(6)
        size: 14
        color: Theme.sub
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(44)

        Label {
            Layout.fillWidth: true
            text: "Remind me"
            size: 16
        }
        Toggle {
            on: root.options.ring
            onFlipped: {
                root.options.ring = !root.options.ring;
                root.plugin.save();
                root.plugin.plan();
            }
        }
    }
    Head {
        text: "Sound of reminders"
    }
    SoundPick {
        Layout.fillWidth: true
        plugin: root.plugin
        current: root.options.sound
        onPicked: sound => {
            root.options.sound = sound;
            root.plugin.save();
        }
    }
    Head {
        text: "Sound when a break starts"
    }
    SoundPick {
        Layout.fillWidth: true
        plugin: root.plugin
        current: root.options.breakSound
        onPicked: sound => {
            root.options.breakSound = sound;
            root.plugin.save();
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(44)
        spacing: Theme.px(16)

        Label {
            Layout.fillWidth: true
            text: "Volume"
            size: 16
        }
        SliderBar {
            Layout.preferredWidth: Theme.px(200)
            wheels: false
            value: root.options.volume / 100
            onMoved: value => root.options.volume = Math.round(value * 100)
            onReleased: {
                root.plugin.save();
                root.plugin.play(root.options.sound);
            }
        }
        Label {
            Layout.preferredWidth: Theme.px(44)
            horizontalAlignment: Text.AlignRight
            text: root.options.volume + "%"
            size: 14
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(44)

        Label {
            Layout.fillWidth: true
            text: "Ring in quiet mode too"
            size: 16
        }
        Toggle {
            on: root.options.quietToo
            onFlipped: {
                root.options.quietToo = !root.options.quietToo;
                root.plugin.save();
            }
        }
    }
}
