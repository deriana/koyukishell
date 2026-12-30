import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.config
import qs.components
import qs.services

ColumnLayout {
    id: root

    property bool shown: false
    property bool headed: true // with a title and a way back

    signal back

    onShownChanged: if (shown)
        Audio.refreshPorts()
    spacing: Theme.px(4)

    component Heading: Label {
        Layout.leftMargin: Theme.px(10)
        Layout.topMargin: Theme.px(6)
        size: 14
        color: Theme.accent
    }

    component Level: RowLayout {
        id: level

        required property PwNode node
        readonly property PwNodeAudio audio: node?.audio ?? null

        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(10)
        Layout.rightMargin: Theme.px(10)
        Layout.preferredHeight: Theme.px(36)
        spacing: Theme.px(10)

        SliderBar {
            Layout.fillWidth: true
            wheels: root.headed
            value: level.audio?.muted ? 0 : level.audio?.volume ?? 0
            onMoved: value => {
                level.audio.muted = false;
                level.audio.volume = value;
            }
        }
        Label {
            Layout.preferredWidth: Theme.px(30)
            horizontalAlignment: Text.AlignRight
            text: level.audio?.muted ? 0 : Math.round((level.audio?.volume ?? 0) * 100)
        }
    }

    PageHeader {
        visible: root.headed
        Layout.fillWidth: true
        title: "Sound"
        switchable: false
        onBack: root.back()
    }

    Heading {
        text: "Output"
    }
    PageList {
        Layout.fillWidth: true
        limit: 160
        values: Audio.sinks

        delegate: PageRow {
            required property var modelData

            icon: /head|bluez/i.test(modelData.name + modelData.description) ? "headphones" : "speaker"
            title: Audio.shortName(modelData)
            current: modelData === Audio.sink
            onClicked: Audio.use(modelData)
        }
    }
    Level {
        node: Audio.sink
    }

    Heading {
        visible: Audio.sources.length > 0
        text: "Input"
    }
    PageList {
        Layout.fillWidth: true
        limit: 160
        values: Audio.sources

        delegate: PageRow {
            required property var modelData

            icon: "mic"
            title: Audio.shortName(modelData)
            current: modelData === Audio.source
            onClicked: Audio.useSource(modelData)
        }
    }
    RowLayout {
        visible: Audio.source !== null
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(10)
        Layout.rightMargin: Theme.px(6)
        Layout.preferredHeight: Theme.px(40)

        Label {
            Layout.fillWidth: true
            text: "Microphone"
        }
        Toggle {
            on: !Audio.micMuted
            onFlipped: Audio.source.audio.muted = !Audio.source.audio.muted
        }
    }

    Heading {
        visible: Audio.apps.length > 0
        text: "Apps"
    }
    Repeater {
        model: Audio.apps

        ColumnLayout {
            id: app

            required property PwNode modelData

            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.px(10)
                Layout.rightMargin: Theme.px(10)
                text: app.modelData.properties["application.name"] || app.modelData.description || app.modelData.name
                elide: Text.ElideRight
            }
            Level {
                node: app.modelData
            }
        }
    }
}
