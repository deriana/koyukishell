import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

ColumnLayout {
    id: root

    property bool shown: false
    property bool headed: true // with a title and a way back
    readonly property bool ready: name.text.trim() !== "" && password.text.length >= 8

    signal back

    function fill(): void {
        name.text = Hotspot.ssid;
        password.text = Hotspot.password;
    }

    function flip(): void {
        if (Hotspot.on)
            Hotspot.stop();
        else if (ready)
            Hotspot.start(name.text.trim(), password.text);
    }

    onShownChanged: if (shown)
        fill()
    spacing: Theme.px(8)

    // The saved name and password arrive a moment after the page opens.
    Connections {
        target: Hotspot
        function onPasswordChanged(): void {
            root.fill();
        }
    }

    PageHeader {
        visible: root.headed
        Layout.fillWidth: true
        title: "Hotspot"
        switchable: false
        onBack: root.back()
    }

    InputField {
        id: name

        visible: !Hotspot.on
        Layout.fillWidth: true
        placeholder: "Name"
    }
    InputField {
        id: password

        visible: !Hotspot.on
        Layout.fillWidth: true
        placeholder: "Password, 8 or more"
        secret: true
        onAccepted: root.flip()
    }

    // For a phone's camera.
    Rectangle {
        visible: Hotspot.on && Hotspot.code !== ""
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: Theme.px(180)
        implicitHeight: implicitWidth
        radius: Theme.radius(18)
        bottomLeftRadius: Theme.radius(6)
        color: "#ffffff"

        Image {
            anchors.fill: parent
            anchors.margins: Theme.px(8)
            source: Hotspot.code
            sourceSize: Qt.size(width * 2, height * 2)
            smooth: false
        }
    }
    Label {
        visible: Hotspot.on
        Layout.alignment: Qt.AlignHCenter
        text: Hotspot.ssid
        size: 17
    }
    Label {
        visible: Hotspot.on
        Layout.alignment: Qt.AlignHCenter
        text: Hotspot.password
        color: Theme.sub
    }

    Label {
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(10)
        Layout.rightMargin: Theme.px(10)
        text: Hotspot.error ? Hotspot.error : Hotspot.wired ? "Shares the internet from the cable." : Hotspot.on ? "No cable is plugged in, so there is no internet to share." : Connectivity.wifiName ? `This disconnects ${Connectivity.wifiName}. Plug in a cable to have internet to share.` : "Plug in a cable to have internet to share."
        size: 14
        color: Hotspot.error ? Theme.alert : Theme.sub
        wrapMode: Text.Wrap
    }
    TextButton {
        Layout.leftMargin: Theme.px(6)
        Layout.bottomMargin: Theme.px(6)
        text: Hotspot.busy ? (Hotspot.on ? "Stopping…" : "Starting…") : Hotspot.on ? "Stop" : "Start"
        primary: !Hotspot.on
        enabled: !Hotspot.busy && Hotspot.possible && (Hotspot.on || root.ready)
        onClicked: root.flip()
    }
}
