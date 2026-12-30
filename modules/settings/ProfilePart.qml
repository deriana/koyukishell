import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// The card as it is in quick settings, with what can be changed about it.
ColumnLayout {
    id: root

    spacing: Theme.px(12)
    Component.onCompleted: Profile.refresh()

    component Line: RowLayout {
        property string name: ""

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(44)
        spacing: Theme.px(8)

        Label {
            Layout.fillWidth: true
            text: parent.name
            size: 16
        }
    }

    ProfileCard {
        Layout.fillWidth: true
        implicitHeight: Theme.px(140)
    }
    Line {
        name: "Picture"

        TextButton {
            visible: Profile.swappable
            enabled: !Profile.busy
            text: "The one before"
            onClicked: Profile.swapPhoto()
        }
        TextButton {
            primary: true
            enabled: !Profile.busy
            text: "Choose"
            onClicked: Profile.choosePhoto()
        }
    }
    Line {
        name: "Banner"

        Segments {
            options: [{ id: "wallpaper", name: "Wallpaper" }, { id: "own", name: "Own picture" }, { id: "none", name: "None" }]
            current: ["wallpaper", "none"].includes(Config.profile.banner) ? Config.profile.banner : "own"
            // Own once more chooses another.
            onPicked: id => {
                if (id === "own") {
                    Profile.chooseBanner();
                } else {
                    Config.profile.banner = id;
                    Config.save();
                }
            }
        }
    }
    Line {
        name: "Name"

        InputField {
            Layout.preferredWidth: Theme.px(260)
            text: Config.profile.name
            placeholder: Profile.name
            onEdited: {
                Config.profile.name = text.trim();
                Config.saveSoon();
            }
        }
    }
    Label {
        Layout.fillWidth: true
        visible: Profile.said !== ""
        text: Profile.said
        size: 14
        color: Theme.alert
    }
}
