import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Every plugin with a switch, and below it what it lets you change.
ColumnLayout {
    id: root

    spacing: Theme.px(10)

    Repeater {
        model: Plugins.found.length

        Rectangle {
            id: card

            required property int index
            readonly property var plugin: Plugins.found[index]
            readonly property var main: Plugins.running[plugin.id] ?? null

            Layout.fillWidth: true
            implicitHeight: lines.implicitHeight + Theme.px(28)
            radius: Theme.radius(18)
            color: Theme.tint(0.06)

            ColumnLayout {
                id: lines

                x: Theme.px(16)
                y: Theme.px(14)
                width: parent.width - x * 2
                spacing: Theme.px(6)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(14)

                    Icon {
                        name: card.plugin.icon
                        size: 24
                        color: card.main ? Theme.accent : Theme.dim
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Label {
                            Layout.fillWidth: true
                            text: card.plugin.name
                            size: 16
                            elide: Text.ElideRight
                        }
                        Label {
                            readonly property string fault: Plugins.faults[card.plugin.id] ?? ""

                            Layout.fillWidth: true
                            text: fault && Plugins.isOn(card.plugin.id) ? fault : card.plugin.about
                            size: 14
                            color: fault && Plugins.isOn(card.plugin.id) ? Theme.alert : Theme.sub
                            wrapMode: Text.Wrap
                        }
                    }
                    Toggle {
                        on: Plugins.isOn(card.plugin.id)
                        onFlipped: Plugins.set(card.plugin.id, !on)
                    }
                }
                Loader {
                    id: more

                    readonly property var main: card.plugin.options ? card.main : null

                    Layout.fillWidth: true
                    visible: main !== null
                    onMainChanged: fill()
                    Component.onCompleted: fill()

                    function fill(): void {
                        if (main)
                            setSource(Plugins.urlOf(card.plugin, "Options.qml"), { plugin: main });
                        else
                            source = "";
                    }
                }
            }
        }
    }
}
