import QtQuick
import Quickshell
import qs.config

// The part of a window that blurs what is behind it: the shape of one card.
// Use as BackgroundEffect.blurRegion on the window.
Region {
    id: root

    property Rectangle card: null
    property bool on: true

    item: on && Theme.frosted ? card : null
    topLeftRadius: card?.topLeftRadius ?? 0
    topRightRadius: card?.topRightRadius ?? 0
    bottomLeftRadius: card?.bottomLeftRadius ?? 0
    bottomRightRadius: card?.bottomRightRadius ?? 0
}
