import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Pictures in rows of four. The arrow keys move a thin ring; the picture in
// use has the bright one.
GridView {
    id: root

    property list<var> pictures: []
    property string current: "" // on the desktop
    property string locked: "" // on the lock screen
    property string asking: "" // the one that shows where it can go
    property int choice: 2
    readonly property list<var> places: [{ id: "home", name: "Desktop" }, { id: "lock", name: "Lock screen" }, { id: "both", name: "Both" }]
    property string busy: "" // the one being fetched
    readonly property int columns: 4

    signal picked(picture: var, where: string)
    signal nearEnd

    // The first time asks where to, the second one does it.
    function accept(): void {
        const picture = pictures[currentIndex];
        if (!picture)
            return;
        if (asking === picture.id)
            put(picture, places[choice].id);
        else
            ask(picture);
    }
    function ask(picture: var): void {
        choice = 2;
        asking = picture.id;
    }
    function put(picture: var, where: string): void {
        asking = "";
        picked(picture, where);
    }

    function step(by: int): void {
        if (asking !== "" && Math.abs(by) === columns) {
            choice = Math.max(0, Math.min(places.length - 1, choice + Math.sign(by)));
            return;
        }
        asking = "";
        select(currentIndex < 0 ? 0 : currentIndex + by);
    }

    function select(index: int): void {
        if (index < 0 || index >= count)
            return;
        currentIndex = index;
        positionViewAtIndex(index, GridView.Contain);
    }

    clip: true
    interactive: false
    pixelAligned: true
    highlightFollowsCurrentItem: false
    keyNavigationEnabled: false
    currentIndex: -1
    cellWidth: Math.floor(width / columns)
    cacheBuffer: Theme.px(400)
    onContentYChanged: if (contentY + height > originY + contentHeight - Theme.px(200))
        nearEnd()
    model: ScriptModel {
        objectProp: "id"
        values: root.pictures
    }

    WheelScroll {
        view: root
    }

    delegate: Item {
        id: cell

        required property var modelData
        required property int index
        readonly property bool used: modelData.id === root.current || modelData.id === root.locked
        readonly property bool asked: modelData.id === root.asking

        width: root.cellWidth
        height: root.cellHeight

        Rectangle {
            id: frame

            width: parent.width - Theme.px(12)
            height: Theme.px(94)
            radius: Theme.radius(18)
            bottomLeftRadius: Theme.radius(6)
            color: "transparent"
            border.width: Theme.px(3)
            border.color: cell.used ? Theme.accent : root.currentIndex === cell.index ? Theme.sub : area.containsMouse ? Theme.tint(0.3) : "transparent"

            ClippingRectangle {
                anchors.fill: parent
                anchors.margins: Theme.px(6)
                radius: Theme.radius(12)
                bottomLeftRadius: Theme.radius(3)
                color: cell.modelData.tone ?? Theme.field

                Image {
                    anchors.fill: parent
                    source: cell.modelData.thumb ?? Wallpapers.stillOf(cell.modelData.id)
                    fillMode: Image.PreserveAspectCrop
                    verticalAlignment: cell.modelData.id === "stairs" ? Image.AlignTop : Image.AlignVCenter
                    sourceSize.width: Theme.px(300)
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.quick
                        }
                    }
                }
                // What it is, and where it is in use.
                Row {
                    x: Theme.px(6)
                    y: Theme.px(6)
                    spacing: Theme.px(4)
                    visible: !cell.asked

                    Repeater {
                        model: [["play", cell.modelData.moving ?? false], ["home", cell.used && root.locked !== root.current && cell.modelData.id === root.current], ["lock", cell.used && root.locked !== root.current && cell.modelData.id === root.locked]].filter(b => b[1]).map(b => b[0])

                        Rectangle {
                            required property string modelData

                            width: Theme.px(22)
                            height: width
                            radius: Theme.radius(11)
                            color: Theme.solid

                            Icon {
                                anchors.centerIn: parent
                                name: parent.modelData
                                size: 14
                                color: Theme.accent
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    visible: root.busy === cell.modelData.id
                    color: Qt.alpha(Theme.shade, 0.7)

                    Label {
                        anchors.centerIn: parent
                        text: "Getting it"
                        size: 14
                        color: "#ffffff"
                    }
                }
            }
        }
        Label {
            anchors.top: frame.bottom
            anchors.topMargin: Theme.px(6)
            x: Theme.px(6)
            width: frame.width - Theme.px(8)
            text: cell.modelData.name
            textFormat: Text.PlainText
            size: 14
            elide: Text.ElideRight
        }

        MouseArea {
            id: area

            width: frame.width
            height: parent.height - Theme.px(6)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.currentIndex = cell.index;
                root.ask(cell.modelData);
            }
        }
        ClippingRectangle {
            anchors.fill: frame
            anchors.margins: Theme.px(6)
            visible: opacity > 0
            enabled: cell.asked
            opacity: cell.asked ? 1 : 0
            radius: Theme.radius(12)
            bottomLeftRadius: Theme.radius(3)
            color: Qt.alpha(Theme.solid, 0.92)

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.hover
                }
            }

            Column {
                anchors.fill: parent

                Repeater {
                    model: root.places

                    Rectangle {
                        id: place

                        required property var modelData
                        required property int index
                        readonly property bool on: root.choice === index

                        width: parent.width
                        height: parent.height / 3
                        color: on ? Theme.accent : "transparent"

                        Label {
                            anchors.centerIn: parent
                            text: place.modelData.name
                            size: 14
                            color: place.on ? Theme.ink : Theme.text
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: root.choice = place.index
                            onClicked: root.put(cell.modelData, place.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
