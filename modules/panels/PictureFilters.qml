import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Narrows an online search by shape, smallest size and colour.
ColumnLayout {
    id: root

    signal changed

    function choose(key: string, value: string): void {
        Wallhaven.choose(key, value);
        changed();
    }

    spacing: Theme.px(10)

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.px(8)

        Segments {
            options: Wallhaven.shapes
            current: Config.pictures.shape
            onPicked: id => root.choose("shape", id)
        }
        Item {
            Layout.fillWidth: true
        }
        Segments {
            options: Wallhaven.sizes
            current: Config.pictures.least
            onPicked: id => root.choose("least", id)
        }
    }

    Row {
        id: dots

        readonly property real cell: width / Wallhaven.colours.length

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(26)

        Repeater {
            model: Wallhaven.colours

            // Clicking the one in use takes it off again.
            MouseArea {
                id: dot

                required property string modelData
                readonly property bool on: Config.pictures.colour === modelData

                width: dots.cell
                height: dots.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.choose("colour", on ? "" : modelData)

                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.px(dot.on ? 24 : 18)
                    height: width
                    radius: Theme.radius(12)
                    color: "transparent"
                    border.width: dot.on ? Theme.px(2) : 0
                    border.color: Theme.accent

                    Rectangle {
                        anchors.centerIn: parent
                        width: Theme.px(dot.containsMouse && !dot.on ? 20 : 16)
                        height: width
                        radius: Theme.radius(8)
                        color: "#" + dot.modelData
                        border.width: 1
                        border.color: Theme.tint(0.3)
                    }
                }
            }
        }
    }
}
