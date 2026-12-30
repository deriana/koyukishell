import QtQuick
import Quickshell
import qs.config

// A card that hangs off the bar. It knows which side the bar is on, leaves the
// gap from the design, and tightens the corners that face the bar.
PopupWindow {
    id: root

    required property string position
    required property Item target
    property string align: "center" // start, center, end: where along the target it sits
    property real gap: 9
    property real cardWidth: 324
    property real padding: 14
    property real round: 24
    property real tight: 8
    property bool shown: false
    default property alias content: holder.data

    readonly property alias hovered: hover.hovered
    readonly property bool vertical: position === "left" || position === "right"
    readonly property int space: Theme.px(gap)

    function corner(top: bool, left: bool): real {
        const facing = position === "top" ? top : position === "bottom" ? !top : position === "left" ? left : !left;
        const atStart = vertical ? top : left;
        return Theme.radius(facing && (align === "center" || (align === "start") === atStart) ? tight : round);
    }

    visible: shown
    color: "transparent"
    implicitWidth: card.width + (vertical ? space : 0)
    implicitHeight: card.height + (vertical ? 0 : space)

    anchor.item: target
    anchor.adjustment: PopupAdjustment.Slide
    anchor.edges: {
        const side = ({ top: Edges.Bottom, bottom: Edges.Top, left: Edges.Right, right: Edges.Left })[position];
        const upright = position === "left" || position === "right"; // "vertical" may lag behind here
        const along = align === "center" ? 0 : upright ? (align === "start" ? Edges.Top : Edges.Bottom) : (align === "start" ? Edges.Left : Edges.Right);
        return side | along;
    }
    anchor.gravity: {
        const side = ({ top: Edges.Bottom, bottom: Edges.Top, left: Edges.Right, right: Edges.Left })[position];
        const upright = position === "left" || position === "right"; // "vertical" may lag behind here
        const along = align === "center" ? 0 : upright ? (align === "start" ? Edges.Bottom : Edges.Top) : (align === "start" ? Edges.Right : Edges.Left);
        return side | along;
    }

    onVisibleChanged: if (visible)
        appear.restart()

    // Covers the gap too, so the pointer can cross from the bar.
    HoverHandler {
        id: hover
    }

    Rectangle {
        id: card

        x: root.position === "left" ? root.space : 0
        y: root.position === "top" ? root.space : 0
        width: Theme.px(root.cardWidth)
        height: holder.childrenRect.height + Theme.px(root.padding) * 2
        color: Theme.solid
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        topLeftRadius: root.corner(true, true)
        topRightRadius: root.corner(true, false)
        bottomLeftRadius: root.corner(false, true)
        bottomRightRadius: root.corner(false, false)

        Item {
            id: holder

            x: Theme.px(root.padding)
            y: x
            width: parent.width - x * 2
            height: childrenRect.height
        }

        ParallelAnimation {
            id: appear

            NumberAnimation {
                target: card
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.quick
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: card
                property: "scale"
                from: 0.97
                to: 1
                duration: Theme.quick
                easing.type: Easing.OutCubic
            }
        }
    }
}
