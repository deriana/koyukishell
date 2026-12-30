import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// The apps in the background, and the menu of one of them. A click opens the app, the
// right button or the arrow its menu.
BarPopup {
    id: root

    property var item: null // whose menu is open
    property list<var> trail: [] // the menus down to the one on screen: { menu, title }

    signal done

    function openMenu(app: var): void {
        if (!app.hasMenu)
            return;
        item = app;
        trail = [{ menu: app.menu, title: Tray.nameOf(app) }];
    }

    function back(): bool {
        if (trail.length === 0)
            return false;
        trail = trail.slice(0, -1);
        if (trail.length === 0)
            item = null;
        return true;
    }

    function start(app: var): void {
        if (app.onlyMenu && !Tray.windowOf(app) && !Tray.entryOf(app)) {
            openMenu(app);
            return;
        }
        Tray.start(app);
        done();
    }

    align: "end"
    cardWidth: 290
    reserve: 460
    onShownChanged: {
        trail = [];
        item = null;
        if (shown && Tray.asked)
            openMenu(Tray.asked);
        Tray.asked = null;
    }

    // It can quit while its menu is open.
    Connections {
        target: Tray
        // Asked for with the popup open: another one's menu, or the same one's again.
        function onAskedChanged(): void {
            if (!root.shown || !Tray.asked)
                return;
            if (Tray.asked === root.item)
                root.done();
            else
                root.openMenu(Tray.asked);
            Tray.asked = null;
        }
        function onItemsChanged(): void {
            if (root.item && !Tray.items.includes(root.item)) {
                root.trail = [];
                root.item = null;
            }
        }
    }

    // Every menu on the way stays open, or the ones in it would go. There is always one
    // for each depth, since the rows cannot wait for one to be made.
    Instantiator {
        id: openers

        model: 6

        QsMenuOpener {
            required property int index

            menu: root.trail[index]?.menu ?? null
        }
    }

    Column {
        width: parent.width
        spacing: Theme.px(2)
        visible: root.trail.length === 0

        Repeater {
            model: Tray.items

            Cut {
                id: app

                required property var modelData

                width: parent.width
                height: Theme.px(44)
                round: 14
                tight: 5
                color: Theme.tint(area.containsMouse ? 0.12 : 0)

                IconImage {
                    id: picture

                    x: Theme.px(10)
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: Theme.px(24)
                    source: app.modelData.icon
                }
                Rectangle {
                    visible: Tray.calling(app.modelData)
                    x: picture.x + picture.width - width / 2
                    y: picture.y - height / 4
                    width: Theme.px(9)
                    height: width
                    radius: width / 2
                    color: Theme.alert
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Theme.px(46)
                    width: parent.width - x - Theme.px(44)
                    text: Tray.nameOf(app.modelData)
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.openMenu(app.modelData);
                        else if (event.button === Qt.MiddleButton)
                            app.modelData.secondaryActivate();
                        else
                            root.start(app.modelData);
                    }
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.px(5)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: app.modelData.hasMenu
                    icon: "right"
                    iconSize: 16
                    iconColor: Theme.sub
                    side: 34
                    round: 12
                    onClicked: root.openMenu(app.modelData)
                }
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.px(4)
        visible: root.trail.length > 0

        RowLayout {
            width: parent.width
            spacing: Theme.px(4)

            IconButton {
                icon: "left"
                iconColor: Theme.accent
                side: 34
                onClicked: root.back()
            }
            Label {
                Layout.fillWidth: true
                text: root.trail[root.trail.length - 1]?.title ?? ""
                size: 16
                elide: Text.ElideRight
            }
        }

        Flickable {
            id: view

            width: parent.width
            height: Math.min(contentHeight, Theme.px(380))
            contentHeight: rows.height
            interactive: false
            pixelAligned: true
            clip: true

            WheelScroll {
                view: view
            }

            Column {
                id: rows

                width: view.width

                Repeater {
                    model: root.trail.length > 0 ? openers.objectAt(root.trail.length - 1)?.children ?? null : null

                    Item {
                        id: entry

                        required property var modelData
                        readonly property bool line: modelData.isSeparator
                        readonly property bool marked: modelData.buttonType !== QsMenuButtonType.None

                        width: rows.width
                        height: line ? Theme.px(11) : Theme.px(38)

                        Rectangle {
                            visible: entry.line
                            anchors.centerIn: parent
                            width: parent.width - Theme.px(16)
                            height: Math.max(1, Theme.px(1))
                            color: Theme.tint(0.14)
                        }
                        Cut {
                            visible: !entry.line
                            anchors.fill: parent
                            round: 12
                            tight: 4
                            color: Theme.tint(press.containsMouse && entry.modelData.enabled ? 0.12 : 0)
                            opacity: entry.modelData.enabled ? 1 : 0.45

                            IconImage {
                                id: sign

                                x: Theme.px(10)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !entry.marked && entry.modelData.icon !== ""
                                implicitSize: Theme.px(18)
                                source: entry.modelData.icon
                            }
                            // A tick, or a dot for one of several.
                            Rectangle {
                                x: Theme.px(10)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: entry.marked
                                width: Theme.px(16)
                                height: width
                                radius: entry.modelData.buttonType === QsMenuButtonType.RadioButton ? width / 2 : Theme.radius(5)
                                color: entry.modelData.checkState === Qt.Checked ? Theme.accent : "transparent"
                                border.width: Theme.px(2)
                                border.color: entry.modelData.checkState === Qt.Checked ? Theme.accent : Theme.dim
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                x: entry.marked || sign.visible ? Theme.px(38) : Theme.px(12)
                                width: parent.width - x - Theme.px(entry.modelData.hasChildren ? 34 : 10)
                                text: entry.modelData.text
                                elide: Text.ElideRight
                            }
                            Icon {
                                anchors.right: parent.right
                                anchors.rightMargin: Theme.px(10)
                                anchors.verticalCenter: parent.verticalCenter
                                visible: entry.modelData.hasChildren
                                name: "right"
                                size: 15
                                color: Theme.sub
                            }
                            MouseArea {
                                id: press

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !entry.line && entry.modelData.enabled
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (entry.modelData.hasChildren) {
                                        root.trail = [...root.trail.slice(0, 5), { menu: entry.modelData, title: entry.modelData.text }];
                                        return;
                                    }
                                    entry.modelData.triggered();
                                    root.done();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
