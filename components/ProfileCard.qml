import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.config
import qs.services

// Your picture and name, how long the computer has been on, and a banner that fades in
// from the right.
ClippingRectangle {
    id: root

    property bool shown: true
    property bool pointed: false
    readonly property color ground: Qt.tint(Theme.solid, Theme.tint(pointed ? 0.15 : 0.09))

    implicitHeight: Theme.px(124)
    radius: Theme.radius(20)
    bottomLeftRadius: Theme.radius(7)
    color: ground

    Item {
        anchors.right: parent.right
        width: parent.width * 0.66
        height: parent.height
        visible: Profile.banner !== ""

        Image {
            id: still

            anchors.fill: parent
            source: Profile.banner ? Wallpapers.stillOf(Profile.banner) : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 900
            asynchronous: true
            onStatusChanged: if (status === Image.Error && Config.profile.banner !== "wallpaper" && !Wallpapers.moves(Profile.banner))
                Profile.broken = true
        }
        MovingPicture {
            anchors.fill: parent
            source: Profile.banner && Config.theme.motion && Wallpapers.moves(Profile.banner) ? Wallpapers.sourceOf(Profile.banner) : ""
            playing: root.shown && Wallpapers.awake
        }
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0
                    color: root.ground
                }
                GradientStop {
                    position: 0.4
                    color: Qt.alpha(root.ground, 0.72)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(root.ground, 0.08)
                }
            }
        }
    }

    Item {
        id: portrait

        x: Theme.px(16)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.px(88)
        height: width

        Rectangle {
            id: shape

            anchors.fill: parent
            radius: width / 2
            color: Theme.field
            layer.enabled: true

            Label {
                anchors.centerIn: parent
                text: Profile.name.slice(0, 1).toUpperCase()
                size: 34
                color: Theme.accent
            }
        }
        Image {
            id: face

            anchors.fill: parent
            source: Profile.photo
            cache: false
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: width * 3
            mipmap: true
            asynchronous: true
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: face
            visible: face.status === Image.Ready
            maskEnabled: true
            maskSource: shape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -Theme.px(2)
            radius: width / 2
            color: "transparent"
            border.width: Theme.px(3)
            border.color: Theme.accent
        }
    }
    Column {
        anchors.left: portrait.right
        anchors.leftMargin: Theme.px(16)
        anchors.right: parent.right
        anchors.rightMargin: Theme.px(14)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(2)

        Label {
            width: parent.width
            text: Profile.name
            textFormat: Text.PlainText
            size: 19
            elide: Text.ElideRight
        }
        Repeater {
            model: [SystemInfo.facts.who ?? "", `Up for ${Profile.up}`, SystemInfo.facts.desktop ?? ""]

            Label {
                required property string modelData

                width: parent.width
                text: modelData
                size: 13
                elide: Text.ElideRight
            }
        }
    }
}
