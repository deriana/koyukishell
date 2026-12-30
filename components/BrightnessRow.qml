import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Slider and number for the built-in screen.
RowLayout {
    spacing: Theme.px(10)

    Item {
        implicitWidth: Theme.px(38)
        implicitHeight: Theme.px(36)

        Icon {
            anchors.centerIn: parent
            name: "sun"
            size: 21
            weight: 2
            color: Theme.text
        }
    }
    SliderBar {
        Layout.fillWidth: true
        // The screen never goes below 10%, so the track starts there.
        value: (Brightness.percent - 10) / 90
        onMoved: value => Brightness.set(Math.round(10 + value * 90))
    }
    Label {
        Layout.preferredWidth: Theme.px(30)
        horizontalAlignment: Text.AlignRight
        text: Brightness.percent
    }
}
