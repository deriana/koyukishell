import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Pages at the left, the rows of one of them at the right. A normal window, so
// that what is changed can be seen beside it.
FloatingWindow {
    id: root

    readonly property var page: Pages.all.find(p => p.name === Settings.page) ?? Pages.all[0]
    readonly property string wanted: search.text.trim().toLowerCase()
    readonly property list<var> hits: {
        const out = [];
        for (const p of wanted ? Pages.all : []) {
            for (const r of p.rows) {
                const words = [r.label, p.name, r.words ?? "", ...(Array.isArray(r.options) ? r.options.map(o => o[1]) : [])].join(" ").toLowerCase();
                if (!["head", "note"].includes(r.kind) && words.includes(wanted))
                    out.push({ label: r.label, page: p.name });
            }
        }
        return out;
    }

    function go(name: string, row = ""): void {
        Settings.hit = row;
        Settings.page = name;
        view.contentY = 0;
        if (row)
            reach.restart();
    }

    title: "Settings"
    implicitWidth: Theme.px(880)
    implicitHeight: Theme.px(720)
    minimumSize: Qt.size(Theme.px(640), Theme.px(360))
    color: Theme.solid

    onVisibleChanged: if (!visible)
        Settings.open = false
    Component.onCompleted: {
        Desktop.refresh();
        Defaults.refresh();
        Battery.refresh();
        Brightness.refresh();
        NightLight.check();
        SystemInfo.listFonts();
        SystemInfo.refresh();
        search.focusField();
        if (Settings.hit)
            reach.restart();
    }

    // Brings the row that was looked for into view, once the page is laid out.
    Timer {
        id: reach

        interval: 60
        onTriggered: {
            for (let i = 0; i < rows.count; i++) {
                const row = rows.itemAt(i);
                if (row?.hit)
                    view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, row.mapToItem(column, 0, 0).y - view.height / 3));
            }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const names = Pages.all.map(p => p.name);
            const at = names.indexOf(root.page.name);
            if (event.key === Qt.Key_Escape && search.text)
                search.text = "";
            else if (event.key === Qt.Key_Escape)
                Settings.open = false;
            else if (event.key === Qt.Key_Down && !root.wanted)
                root.go(names[Math.min(names.length - 1, at + 1)]);
            else if (event.key === Qt.Key_Up && !root.wanted)
                root.go(names[Math.max(0, at - 1)]);
            else
                return;
            event.accepted = true;
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: Theme.px(224)
                color: Theme.field

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.px(12)
                    anchors.topMargin: Theme.px(16)
                    spacing: Theme.px(10)

                    // The shell's own mark, and the way to what it runs on.
                    MouseArea {
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.px(10)
                        implicitHeight: Theme.px(34)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.go("About")

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.px(10)

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "koyuki"
                                size: 28
                                color: Theme.accent
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Koyuki Shell"
                                size: 17
                            }
                        }
                    }

                    InputField {
                        id: search

                        Layout.fillWidth: true
                        color: Theme.tint(0.09)
                        icon: "search"
                        placeholder: "Search"
                        onAccepted: if (root.hits.length > 0)
                            root.go(root.hits[0].page, root.hits[0].label)
                    }

                    ListView {
                        id: tabs

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: Theme.px(2)
                        interactive: false
                        pixelAligned: true
                        model: root.wanted ? root.hits : Pages.all.map(p => ({ label: p.name, page: "", icon: p.icon }))

                        WheelScroll {
                            view: tabs
                        }

                        delegate: Cut {
                            id: tab

                            required property var modelData
                            readonly property bool found: modelData.page !== ""
                            readonly property bool current: !found && modelData.label === root.page.name

                            width: tabs.width
                            height: Theme.px(found ? 54 : 37)
                            color: current ? Theme.accent : Theme.tint(area.containsMouse ? 0.1 : 0)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.px(12)
                                anchors.rightMargin: Theme.px(8)
                                spacing: Theme.px(13)

                                Icon {
                                    visible: !tab.found
                                    name: tab.modelData.icon ?? ""
                                    size: 20
                                    weight: 2
                                    color: tab.current ? Theme.ink : Theme.text
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Label {
                                        Layout.fillWidth: true
                                        text: tab.modelData.label
                                        size: tab.found ? 15 : 16
                                        color: tab.current ? Theme.ink : Theme.text
                                        elide: Text.ElideRight
                                    }
                                    Label {
                                        visible: tab.found
                                        text: tab.modelData.page
                                        size: 14
                                        color: Theme.sub
                                    }
                                }
                            }
                            MouseArea {
                                id: area

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tab.found ? root.go(tab.modelData.page, tab.modelData.label) : root.go(tab.modelData.label)
                            }
                        }

                        Label {
                            visible: root.wanted !== "" && root.hits.length === 0
                            x: Theme.px(12)
                            y: Theme.px(8)
                            text: "Nothing found"
                            color: Theme.sub
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: Theme.px(14)
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.px(44)
                    Layout.leftMargin: Theme.px(28)
                    Layout.rightMargin: Theme.px(18)
                    spacing: Theme.px(6)

                    Label {
                        Layout.fillWidth: true
                        text: root.page.name
                        size: 20
                    }
                    TextButton {
                        visible: Pages.changedOn(root.page)
                        text: "Reset"
                        onClicked: Pages.reset(root.page)
                    }
                    IconButton {
                        icon: "close"
                        iconSize: 19
                        side: 36
                        onClicked: Settings.open = false
                    }
                }

                Flickable {
                    id: view

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    interactive: false
                    pixelAligned: true
                    contentHeight: column.implicitHeight + Theme.px(24)

                    WheelScroll {
                        view: view
                    }

                    ColumnLayout {
                        id: column

                        x: Theme.px(28)
                        width: view.width - Theme.px(56)
                        spacing: 0

                        Repeater {
                            id: rows

                            model: root.page.rows

                            SettingRow {
                                shown: root.visible
                            }
                        }
                    }
                }
            }
        }
    }
}
