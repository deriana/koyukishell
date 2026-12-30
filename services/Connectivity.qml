pragma Singleton

import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking

// Wi-Fi, cable and Bluetooth, as the bar and quick settings show them.
Singleton {
    id: root

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property string wifiName: wifi?.networks.values.find(n => n.connected)?.name ?? ""
    readonly property bool online: Networking.devices.values.some(d => d.connected && (d.type === DeviceType.Wifi || d.type === DeviceType.Wired))

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: adapter?.enabled ?? false
    readonly property string bluetoothName: Bluetooth.devices.values.find(d => d.connected)?.name ?? ""

    readonly property bool airplane: !wifiOn && !bluetoothOn

    function setWifi(on: bool): void {
        Networking.wifiEnabled = on;
    }

    function setBluetooth(on: bool): void {
        if (adapter)
            adapter.enabled = on;
    }

    function setAirplane(on: bool): void {
        setWifi(!on);
        setBluetooth(!on);
    }
}
