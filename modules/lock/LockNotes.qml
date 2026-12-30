import QtQuick
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// What came in since the screen was locked, by app. Who else looks at the screen gets
// to see the app and how many, not the words, unless that is chosen.
Rectangle {
    id: root

    readonly property bool words: Config.lock.notes === "text" && Config.notifications.bodies
    property real room: Infinity // above it the password has to stay in sight
    readonly property int most: {
        const each = Theme.px(words ? 46 : 38), fits = Math.floor((room - Theme.px(12)) / each);
        return Math.max(1, Math.min(3, groups.length > fits ? Math.floor((room - Theme.px(40)) / each) : fits));
    }
    readonly property list<var> groups: {
        if (Config.lock.notes === "off" || Config.notifications.quiet)
            return [];
        const all = [];
        // The shell's own only when they matter, such as a battery that runs out.
        for (const note of Notifications.items.filter(n => n.time >= Lock.since && (n.app ? !Notifications.isMuted(n.app) : n.urgent))) {
            const group = all.find(g => g.app === note.app && note.app);
            if (group)
                group.count++;
            else
                all.push({ app: note.app, title: note.title, body: note.body, icon: note.icon, symbol: note.symbol, count: 1 });
        }
        return all;
    }

    visible: groups.length > 0
    implicitHeight: column.implicitHeight + Theme.px(20)
    radius: Theme.radius(26)
    bottomLeftRadius: Theme.radius(8)
    color: Theme.panel

    Column {
        id: column

        x: Theme.px(14)
        y: Theme.px(10)
        width: parent.width - x * 2
        spacing: Theme.px(8)

        Repeater {
            model: root.groups.slice(0, root.most)

            Item {
                id: row

                required property var modelData

                width: column.width
                height: Math.max(Theme.px(30), lines.height)

                IconImage {
                    id: picture

                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.icon !== ""
                    implicitSize: Theme.px(24)
                    source: row.modelData.icon
                }
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !picture.visible
                    name: row.modelData.symbol
                    size: 22
                    color: Theme.accent
                }
                Column {
                    id: lines

                    anchors.verticalCenter: parent.verticalCenter
                    x: Theme.px(36)
                    width: count.x - x - Theme.px(10)

                    Label {
                        width: parent.width
                        text: root.words || !row.modelData.app ? row.modelData.title : row.modelData.app
                        elide: Text.ElideRight
                    }
                    Label {
                        width: parent.width
                        visible: root.words && text !== ""
                        text: row.modelData.body.replace(/\s+/g, " ")
                        size: 14
                        color: Theme.sub
                        elide: Text.ElideRight
                    }
                }
                Label {
                    id: count

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.app !== "" && (!root.words || row.modelData.count > 1)
                    text: root.words ? `+${row.modelData.count - 1}` : `${row.modelData.count} new`
                    size: 14
                    color: Theme.sub
                }
            }
        }
        Label {
            visible: root.groups.length > root.most
            text: `and ${root.groups.length - root.most} more ${root.groups.length - root.most === 1 ? "app" : "apps"}`
            size: 14
            color: Theme.sub
        }
    }
}
