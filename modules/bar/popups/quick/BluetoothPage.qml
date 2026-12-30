import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.config
import qs.components
import qs.services

ColumnLayout {
    id: root

    property bool shown: false
    property string opened: "" // address of the unfolded device
    readonly property bool on: Connectivity.bluetoothOn
    readonly property var devices: {
        const wanted = search.text.trim().toLowerCase();
        return Bluetooth.devices.values.filter(d => (d.paired || named(d)) && d.name.toLowerCase().includes(wanted)).sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name));
    }

    signal back

    // Devices that never said their name show up as an address; those are noise.
    function named(device: BluetoothDevice): bool {
        return device.name !== "" && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(device.name);
    }

    function iconFor(kind: string): string {
        return /head|audio/.test(kind) ? "headphones" : /keyboard/.test(kind) ? "keyboard" : /mouse|tablet/.test(kind) ? "mouse" : /gaming/.test(kind) ? "gamepad" : /phone/.test(kind) ? "phone" : "bluetooth";
    }

    onShownChanged: {
        opened = "";
        search.text = "";
    }
    spacing: Theme.px(8)

    // Looks for devices only while this page is on screen.
    Binding {
        target: Connectivity.adapter
        property: "discovering"
        value: root.shown && root.on
        when: Connectivity.adapter !== null && root.on
    }

    PageHeader {
        Layout.fillWidth: true
        title: "Bluetooth"
        busy: Connectivity.adapter?.discovering ?? false
        switchable: Connectivity.adapter !== null
        on: root.on
        onBack: root.back()
        onFlipped: Connectivity.setBluetooth(!root.on)
    }

    InputField {
        id: search

        visible: root.on
        Layout.fillWidth: true
        icon: "search"
        placeholder: "Search devices"
    }

    Label {
        visible: !root.on || root.devices.length === 0
        Layout.margins: Theme.px(10)
        text: !Connectivity.adapter ? "No Bluetooth adapter" : !root.on ? "Bluetooth is off" : search.text ? "Nothing found" : "Looking for devices"
        color: Theme.sub
    }

    PageList {
        Layout.fillWidth: true
        values: root.on ? root.devices : []

        delegate: PageRow {
            id: row

            required property var modelData
            property bool joining: false // asked to pair here, so connect once paired

            icon: root.iconFor(modelData.icon)
            title: modelData.name
            note: modelData.pairing ? "Pairing…" : modelData.state === BluetoothDeviceState.Connecting ? "Connecting…" : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…" : modelData.connected ? (modelData.batteryAvailable ? `Connected, ${Math.round(modelData.battery * 100)}%` : "Connected") : modelData.paired ? "Saved" : ""
            current: modelData.connected
            open: root.opened === modelData.address
            onClicked: root.opened = open ? "" : modelData.address

            Connections {
                target: row.modelData
                function onPairedChanged(): void {
                    if (row.modelData.paired && row.joining) {
                        row.joining = false;
                        row.modelData.trusted = true;
                        row.modelData.connect();
                    }
                }
                function onPairingChanged(): void {
                    if (!row.modelData.pairing && row.joining && !row.modelData.paired) {
                        row.joining = false;
                        row.error = "Could not pair";
                    }
                }
                function onConnectedChanged(): void {
                    if (row.modelData.connected)
                        row.error = "";
                }
            }

            RowLayout {
                spacing: Theme.px(8)

                TextButton {
                    visible: !row.modelData.connected
                    text: row.modelData.pairing ? "Cancel" : row.modelData.paired ? "Connect" : "Pair"
                    primary: !row.modelData.pairing
                    enabled: row.modelData.state !== BluetoothDeviceState.Connecting
                    onClicked: {
                        row.error = "";
                        if (row.modelData.pairing) {
                            row.joining = false;
                            row.modelData.cancelPair();
                        } else if (row.modelData.paired) {
                            row.modelData.connect();
                        } else {
                            row.joining = true;
                            row.modelData.pair();
                        }
                    }
                }
                TextButton {
                    visible: row.modelData.connected
                    text: "Disconnect"
                    onClicked: row.modelData.disconnect()
                }
                TextButton {
                    visible: row.modelData.paired
                    text: "Forget"
                    danger: true
                    onClicked: row.modelData.forget()
                }
            }
        }
    }

    RowLayout {
        visible: root.on
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(10)
        Layout.rightMargin: Theme.px(6)
        Layout.preferredHeight: Theme.px(40)

        Label {
            Layout.fillWidth: true
            text: "Visible to other devices"
        }
        Toggle {
            on: Connectivity.adapter?.discoverable ?? false
            onFlipped: Connectivity.adapter.discoverable = !Connectivity.adapter.discoverable
        }
    }
}
