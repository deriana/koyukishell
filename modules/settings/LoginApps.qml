import QtQuick
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// The apps that open after a login: those chosen, and a field to find more.
Column {
    id: root

    spacing: Theme.px(4)

    component Row: Item {
        id: row

        property string app: ""
        property bool on: false

        signal pressed

        width: root.width
        height: Theme.px(44)

        IconImage {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            implicitSize: Theme.px(24)
            source: Apps.iconOf(row.app)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            x: Theme.px(36)
            width: button.x - x - Theme.px(10)
            text: Apps.nameOf(row.app)
            elide: Text.ElideRight
        }
        TextButton {
            id: button

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: Theme.px(34)
            text: row.on ? "Remove" : "Add"
            onClicked: row.pressed()
        }
    }

    Repeater {
        model: Startup.chosen

        Row {
            required property string modelData

            app: modelData
            on: true
            onPressed: Startup.set(modelData, false)
        }
    }

    InputField {
        id: field

        width: root.width
        icon: "search"
        placeholder: "Add an app"
        onAccepted: if (results.model.length > 0)
            results.add(results.model[0])
    }

    Repeater {
        id: results

        function add(id: string): void {
            Startup.set(id, true);
            field.text = "";
        }

        model: field.text.trim() ? Apps.search(field.text).filter(a => !Startup.has(a.id)).slice(0, 5).map(a => a.id) : []

        Row {
            required property string modelData

            app: modelData
            onPressed: results.add(modelData)
        }
    }
}
