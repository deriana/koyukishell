import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

SearchPanel {
    id: root

    property bool sure: false
    property bool loading: false

    name: "clipboard"
    cardWidth: 560
    cardHeight: 586
    placeholder: "Search copied items"
    emptyText: Clipboard.all.length > 0 ? "Nothing found" : "Nothing copied yet"
    entryKey: "key"
    footed: Clipboard.loose > 0
    results: Clipboard.search(query)
    onOpened: {
        sure = false;
        loading = true;
        Clipboard.refresh();
    }
    // Items copied since last time arrive above the selection; start at the newest.
    Connections {
        target: Clipboard
        function onRead(): void {
            if (root.loading)
                Qt.callLater(root.toTop);
            root.loading = false;
        }
    }
    // Read once ahead, so that the first time opens as fast as the rest.
    Timer {
        running: true
        interval: 4000
        onTriggered: Clipboard.refresh()
    }
    onPicked: entry => {
        Clipboard.copy(entry, false);
        Panels.close();
    }
    onPickedShift: entry => {
        Clipboard.copy(entry, true);
        Panels.close();
    }

    delegate: PanelRow {
        id: row

        required property var modelData

        height: Theme.px(60)
        onClicked: root.picked(modelData)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(8)
            anchors.rightMargin: Theme.px(8)
            spacing: Theme.px(2)

            ClippingRectangle {
                implicitWidth: Theme.px(64)
                implicitHeight: Theme.px(44)
                topLeftRadius: Theme.radius(13)
                topRightRadius: Theme.radius(13)
                bottomRightRadius: Theme.radius(13)
                bottomLeftRadius: Theme.radius(4)
                color: row.modelData.kind === "colour" ? row.modelData.text : row.tile

                Loader {
                    id: picture

                    anchors.fill: parent
                    active: row.modelData.kind === "picture"
                    sourceComponent: ClipPicture {
                        entry: row.modelData
                    }
                }
                Icon {
                    anchors.centerIn: parent
                    visible: row.modelData.kind !== "colour" && picture.item?.status !== Image.Ready
                    name: ({ text: "lines", link: "link", picture: "picture", file: "package" })[row.modelData.kind] ?? "lines"
                    size: 21
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.px(12)
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    text: row.modelData.text
                    textFormat: Text.PlainText
                    size: 16
                    color: row.ink
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
                Label {
                    Layout.fillWidth: true
                    text: row.modelData.note
                    size: 14
                    color: row.subInk
                    elide: Text.ElideRight
                }
            }
            // Files are pasted as files; this, or Shift and Enter, gives their path instead.
            IconButton {
                visible: row.modelData.paths !== undefined
                icon: "lines"
                iconSize: 19
                iconWeight: 2
                iconColor: row.ink
                onClicked: root.pickedShift(row.modelData)
            }
            IconButton {
                icon: row.modelData.file ? "pinned" : "pin"
                iconSize: 19
                iconWeight: 2
                iconColor: row.ink
                onClicked: row.modelData.file ? Clipboard.unpin(row.modelData) : Clipboard.pin(row.modelData)
            }
            IconButton {
                icon: "close"
                iconSize: 17
                iconColor: row.ink
                onClicked: Clipboard.remove(row.modelData)
            }
        }
    }

    // There is no way back from this, so it asks once.
    TextButton {
        text: root.sure ? `Clear ${Clipboard.loose} items?` : "Clear all but pinned"
        danger: root.sure
        onClicked: {
            if (root.sure)
                Clipboard.clear();
            root.sure = !root.sure;
        }
    }
}
