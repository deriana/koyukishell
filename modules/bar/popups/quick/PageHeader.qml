import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Back button, title, and optionally a switch for the whole page.
RowLayout {
    id: root

    property string title: ""
    property bool busy: false
    property bool switchable: true
    property bool on: false

    signal back
    signal flipped

    spacing: Theme.px(8)
    height: Theme.px(44)

    IconButton {
        icon: "left"
        iconColor: Theme.accent
        onClicked: root.back()
    }
    Label {
        text: root.title
        size: 18
    }
    Label {
        Layout.fillWidth: true
        text: root.busy ? "Searching…" : ""
        size: 14
        color: Theme.dim
    }
    Toggle {
        visible: root.switchable
        Layout.rightMargin: Theme.px(6)
        on: root.on
        onFlipped: root.flipped()
    }
}
