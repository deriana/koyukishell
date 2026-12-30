import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Mute button, slider and number for the current output.
RowLayout {
    spacing: Theme.px(10)

    IconButton {
        icon: Audio.headphones ? "headphones" : "speaker"
        iconSize: 21
        iconWeight: 2
        iconColor: Audio.muted ? Theme.dim : Theme.text
        slashed: Audio.muted
        onClicked: Audio.toggleMute()
    }
    SliderBar {
        Layout.fillWidth: true
        value: Audio.muted ? 0 : Audio.volume / 100
        onMoved: value => Audio.setVolume(Math.round(value * 100))
    }
    Label {
        Layout.preferredWidth: Theme.px(30)
        horizontalAlignment: Text.AlignRight
        text: Audio.muted ? 0 : Audio.volume
    }
}
