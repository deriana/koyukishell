import QtQuick
import qs.config
import qs.components

// The four sounds, a file of your own, or none. A click plays it.
Flow {
    id: root

    required property var plugin
    property string current: ""
    property bool standard: false // offers "as set in general" as well
    readonly property bool own: current.startsWith("/")

    signal picked(sound: string)

    spacing: Theme.px(6)

    Repeater {
        model: [...(root.standard ? [["", "As set"]] : []), ...root.plugin.sounds, ["own", root.own ? root.current.split("/").pop().replace(/\.\w+$/, "").slice(0, 18) : "Your own"], ["off", "None"]]

        Cut {
            id: chip

            required property var modelData
            readonly property bool on: modelData[0] === "own" ? root.own : root.current === modelData[0]

            width: name.implicitWidth + Theme.px(20)
            height: Theme.px(30)
            round: 11
            tight: 4
            color: on ? Theme.accent : Theme.tint(area.containsMouse ? 0.17 : 0.1)

            Label {
                id: name

                anchors.centerIn: parent
                text: chip.modelData[1]
                size: 13
                color: chip.on ? Theme.ink : Theme.text
            }
            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (chip.modelData[0] === "own") {
                        root.plugin.choose(path => root.picked(path));
                    } else {
                        root.picked(chip.modelData[0]);
                        root.plugin.play(chip.modelData[0] || root.plugin.options.sound);
                    }
                }
            }
        }
    }
}
