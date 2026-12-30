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
    property string busy: "" // the one being fetched
    property int coming: 0 // places to hold for pictures on their way
    readonly property int columns: 4

    signal picked(picture: var)
    signal nearEnd

    function step(by: int): void {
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

    footer: Item {
        width: root.width
        height: Math.ceil(root.coming / root.columns) * root.cellHeight

        Repeater {
            model: root.coming

            Item {
                id: place

                required property int index

                x: index % root.columns * root.cellWidth
                y: Math.floor(index / root.columns) * root.cellHeight

                Skeleton {
                    x: Theme.px(6)
                    y: Theme.px(6)
                    width: root.cellWidth - Theme.px(24)
                    height: Theme.px(82)
                    radius: Theme.radius(12)
                    bottomLeftRadius: Theme.radius(3)
                }
                Skeleton {
                    x: Theme.px(6)
                    y: Theme.px(103)
                    width: Theme.px(84)
                    height: Theme.px(12)
                    radius: Theme.radius(6)
                }
            }
        }
    }

    delegate: Item {
        id: cell

        required property var modelData
        required property int index
        readonly property bool used: modelData.id === root.current || modelData.id === root.locked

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

                Skeleton {
                    anchors.fill: parent
                    tone: Theme.tint(0)
                    on: thumb.status === Image.Loading
                }
                Image {
                    id: thumb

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
                root.picked(cell.modelData);
            }
        }
    }
}
