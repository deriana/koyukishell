import QtQuick
import qs.config

// The signature shape: rounded, with a tighter bottom-left corner.
Rectangle {
    property real round: 14
    property real tight: 5

    radius: Theme.radius(round)
    bottomLeftRadius: Theme.radius(tight)
}
