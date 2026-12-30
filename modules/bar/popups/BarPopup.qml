import QtQuick
import Quickshell
import Quickshell.Widgets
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
    // Room for a card that changes height. The window keeps this size, because
    // resizing it on every frame would stutter; only the card takes the pointer.
    property real reserve: 0
    property real reveal: shown ? 1 : 0
    default property alias content: holder.data
    property alias backdrop: behind.data // fills the card, under the content

    readonly property alias hovered: hover.hovered
    readonly property bool vertical: position === "left" || position === "right"
    readonly property int space: Theme.px(gap)

    function corner(top: bool, left: bool): real {
        const facing = position === "top" ? top : position === "bottom" ? !top : position === "left" ? left : !left;
        const atStart = vertical ? top : left;
        return Theme.radius(facing && (align === "center" || (align === "start") === atStart) ? tight : round);
    }

    Behavior on reveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    visible: shown || reveal > 0
    color: "transparent"
    implicitWidth: card.width + (vertical ? space : 0)
    implicitHeight: Math.max(card.height, Math.min(Theme.px(reserve), (screen?.height ?? 1080) - Theme.px(80))) + (vertical ? 0 : space)
    mask: Region {
        item: live
    }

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

    // The card and the gap, so the pointer can cross from the bar.
    Item {
        id: live

        x: 0
        y: root.position === "top" ? 0 : card.y
        width: root.width
        height: card.height + (root.vertical ? 0 : root.space)
    }

    // On the window itself: rows in the card would hide the pointer from a sibling.
    HoverHandler {
        id: hover
    }

    Rectangle {
        id: card

        x: root.position === "left" ? root.space : 0
        y: {
            const spare = root.height - height;
            if (root.vertical)
                return root.align === "start" ? 0 : root.align === "end" ? spare : Math.round(spare / 2);
            return root.position === "top" ? root.space : spare - root.space;
        }
        opacity: root.reveal
        scale: 0.97 + 0.03 * root.reveal
        width: Theme.px(root.cardWidth)
        height: holder.childrenRect.height + Theme.px(root.padding) * 2
        color: Theme.panel
        border.width: Theme.dark ? 0 : 1
        border.color: Theme.tint(0.16)
        topLeftRadius: root.corner(true, true)
        topRightRadius: root.corner(true, false)
        bottomLeftRadius: root.corner(false, true)
        bottomRightRadius: root.corner(false, false)

        ClippingRectangle {
            id: behind

            anchors.fill: parent
            color: "transparent"
            topLeftRadius: card.topLeftRadius
            topRightRadius: card.topRightRadius
            bottomLeftRadius: card.bottomLeftRadius
            bottomRightRadius: card.bottomRightRadius
        }
        Item {
            id: holder

            x: Theme.px(root.padding)
            y: x
            width: parent.width - x * 2
            height: childrenRect.height
        }
    }
}
