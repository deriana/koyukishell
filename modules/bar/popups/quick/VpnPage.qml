import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

ColumnLayout {
    id: root

    property bool shown: false
    property bool headed: true // with a title and a way back
    property string opened: ""

    signal back
    signal leave // a window of its own comes up

    onShownChanged: opened = ""
    spacing: Theme.px(8)

    PageHeader {
        visible: root.headed
        Layout.fillWidth: true
        title: "VPN"
        switchable: false
        onBack: root.back()
    }

    Label {
        visible: Vpn.all.length === 0
        Layout.margins: Theme.px(10)
        text: "No VPN yet"
        color: Theme.sub
    }

    PageList {
        Layout.fillWidth: true
        limit: root.headed ? 330 : 5000
        objectProp: "id"
        values: Vpn.all

        delegate: PageRow {
            id: row

            required property var modelData
            readonly property bool busy: Vpn.busy === modelData.id
            readonly property bool failed: Vpn.failed === modelData.id

            icon: "shield"
            title: modelData.name
            note: busy ? (modelData.on ? "Disconnecting…" : "Connecting…") : modelData.note || (modelData.on ? "Connected" : modelData.kind)
            error: failed && !busy ? Vpn.error : ""
            current: modelData.on
            open: root.opened === modelData.id
            onClicked: root.opened = open ? "" : modelData.id

            InputField {
                id: user

                visible: row.failed && Vpn.asks
                Layout.fillWidth: true
                placeholder: "User name"
                onAccepted: password.focusField()
            }
            InputField {
                id: password

                visible: user.visible
                Layout.fillWidth: true
                placeholder: "Password"
                secret: true
                onAccepted: row.go()
            }
            RowLayout {
                spacing: Theme.px(8)

                TextButton {
                    text: row.modelData.on ? "Disconnect" : "Connect"
                    primary: !row.modelData.on
                    enabled: Vpn.busy === ""
                    onClicked: row.go()
                }
                TextButton {
                    visible: row.modelData.id !== "netbird" && !row.modelData.on
                    text: "Forget"
                    danger: true
                    enabled: Vpn.busy === ""
                    onClicked: Vpn.forget(row.modelData)
                }
            }

            function go(): void {
                if (user.visible && user.text && password.text) {
                    Vpn.signIn(modelData, user.text, password.text);
                    password.text = "";
                } else {
                    Vpn.set(modelData, !modelData.on);
                }
            }
        }
    }

    TextButton {
        Layout.leftMargin: Theme.px(6)
        Layout.bottomMargin: Theme.px(6)
        text: "Add from a file"
        onClicked: {
            root.leave();
            Vpn.add();
        }
    }
}
