import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.config
import qs.components
import qs.services

ColumnLayout {
    id: root

    property bool shown: false
    property bool headed: true // with a title and a way back
    property string opened: "" // name of the unfolded network
    readonly property var networks: {
        const wanted = search.text.trim().toLowerCase();
        return (Connectivity.wifi?.networks.values ?? []).filter(n => n.name && n.name.toLowerCase().includes(wanted)).sort((a, b) => b.connected - a.connected || b.known - a.known || strength(b) - strength(a) || a.name.localeCompare(b.name));
    }

    signal back

    // Rounded to the three icon levels, so small changes do not reorder the list.
    function strength(network: var): int {
        return network.signalStrength > 0.7 ? 3 : network.signalStrength > 0.4 ? 2 : 1;
    }

    onShownChanged: {
        opened = "";
        search.text = "";
    }
    spacing: Theme.px(8)

    // Looks for networks only while this page is on screen.
    Binding {
        target: Connectivity.wifi
        property: "scannerEnabled"
        value: root.shown && Connectivity.wifiOn
        when: Connectivity.wifi !== null
    }

    PageHeader {
        visible: root.headed
        Layout.fillWidth: true
        title: "Wi-Fi"
        busy: Connectivity.wifiOn && Connectivity.wifi !== null
        on: Connectivity.wifiOn
        onBack: root.back()
        onFlipped: Connectivity.setWifi(!Connectivity.wifiOn)
    }

    InputField {
        id: search

        visible: Connectivity.wifiOn
        Layout.fillWidth: true
        icon: "search"
        placeholder: "Search networks"
    }

    Label {
        visible: root.networks.length === 0
        Layout.margins: Theme.px(10)
        text: !Connectivity.wifi ? "No Wi-Fi adapter" : !Connectivity.wifiOn ? "Wi-Fi is off" : search.text ? "Nothing found" : "Looking for networks"
        color: Theme.sub
    }

    PageList {
        Layout.fillWidth: true
        limit: root.headed ? 330 : 5000
        values: Connectivity.wifiOn ? root.networks : []

        delegate: PageRow {
            id: row

            required property var modelData
            readonly property bool isOpen: [WifiSecurityType.Open, WifiSecurityType.Owe].includes(modelData.security)
            readonly property bool simple: [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(modelData.security)
            readonly property bool asks: simple && !modelData.connected && (!modelData.known || error !== "")

            function join(): void {
                if (!asks) {
                    modelData.connect();
                } else if (password.text.length >= 8) {
                    modelData.connectWithPsk(password.text);
                    error = "";
                } else {
                    error = "At least 8 characters";
                }
            }

            icon: "wifi"
            bars: root.strength(modelData)
            title: modelData.name
            note: modelData.state === ConnectionState.Connecting ? "Connecting…" : modelData.state === ConnectionState.Disconnecting ? "Disconnecting…" : modelData.connected ? "Connected" : modelData.known ? "Saved" : ""
            secured: !isOpen
            current: modelData.connected
            open: root.opened === modelData.name
            onClicked: {
                root.opened = open ? "" : modelData.name;
                if (open && asks)
                    password.focusField();
            }

            Connections {
                target: row.modelData
                function onConnectionFailed(reason: int): void {
                    row.error = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout ? "Check the password" : "Could not connect";
                    root.opened = row.modelData.name;
                }
                function onConnectedChanged(): void {
                    if (row.modelData.connected) {
                        row.error = "";
                        password.text = "";
                        root.opened = "";
                    }
                }
            }

            InputField {
                id: password

                visible: row.asks
                Layout.fillWidth: true
                secret: true
                placeholder: "Password"
                onAccepted: row.join()
            }
            Label {
                visible: !row.simple && !row.isOpen && !row.modelData.known
                Layout.fillWidth: true
                Layout.leftMargin: Theme.px(4)
                text: "This network needs a login name. Set it up once with nmtui."
                size: 14
                color: Theme.sub
                wrapMode: Text.Wrap
            }
            RowLayout {
                spacing: Theme.px(8)

                TextButton {
                    visible: !row.modelData.connected && (row.simple || row.isOpen || row.modelData.known)
                    text: "Connect"
                    primary: true
                    enabled: !row.modelData.stateChanging
                    onClicked: row.join()
                }
                TextButton {
                    visible: row.modelData.connected
                    text: "Disconnect"
                    enabled: !row.modelData.stateChanging
                    onClicked: row.modelData.disconnect()
                }
                TextButton {
                    visible: row.modelData.known
                    text: "Forget"
                    danger: true
                    onClicked: row.modelData.forget()
                }
            }
        }
    }
}
