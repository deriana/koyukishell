import QtQuick
import qs.config
import qs.components
import qs.services

// Where the weather is for: the chosen place, or a field to find one.
Column {
    id: root

    spacing: Theme.px(4)

    component Line: Item {
        id: line

        property string name: ""
        property string about: ""
        property string action: ""

        signal pressed

        width: root.width
        height: Theme.px(48)

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: button.x - Theme.px(10)

            Label {
                width: parent.width
                text: line.name
                size: 16
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                visible: text !== ""
                text: line.about
                size: 14
                color: Theme.sub
                elide: Text.ElideRight
            }
        }
        TextButton {
            id: button

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: Theme.px(34)
            text: line.action
            onClicked: line.pressed()
        }
    }

    Line {
        visible: Weather.set
        name: Config.weather.place
        about: Weather.ready ? `${Weather.temperature} ${Weather.summary}${Config.weather.found ? ", found by your connection" : ""}` : Weather.failed ? "Could not reach Open-Meteo" : "Asking for the weather…"
        action: Config.weather.found ? "Change" : "Remove"
        onPressed: Weather.choose(null)
    }

    Line {
        visible: !Weather.set
        name: Config.weather.find ? "Looking for where you are…" : "Find where I am"
        about: "By your internet connection, so it can be a city nearby"
        action: "Find"
        onPressed: Weather.find()
    }

    InputField {
        id: field

        visible: !Weather.set
        width: root.width
        icon: "search"
        placeholder: "Your city"
        onTextChanged: wait.restart()
        onAccepted: if (Weather.places.length > 0)
            root.pick(Weather.places[0])
    }
    Timer {
        id: wait

        interval: 350
        onTriggered: Weather.search(field.text)
    }

    function pick(place: var): void {
        Weather.choose(place);
        field.text = "";
        Weather.places = [];
    }

    Label {
        visible: !Weather.set && Weather.searched !== "" && Weather.places.length === 0
        text: "No such place"
        size: 14
        color: Theme.sub
    }
    Repeater {
        model: Weather.set ? [] : Weather.places

        Line {
            required property var modelData

            name: modelData.name
            about: modelData.about
            action: "Choose"
            onPressed: root.pick(modelData)
        }
    }
}
