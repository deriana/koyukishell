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
    // More cards, after and before this one. Their room is kept free all the time, so
    // that the first card stays where it is. On an upright bar both go away from it.
    property real sideWidth: 0
    property bool sideShown: false
    property bool beforeShown: false
    property real sideReveal: sideShown ? 1 : 0
    property real beforeReveal: beforeShown ? 1 : 0
    property alias side: aside.content
    property alias sideBackdrop: aside.backdrop
    property alias before: ahead.content
    property alias beforeBackdrop: ahead.backdrop
    readonly property int sideRoom: sideWidth > 0 ? Theme.px(sideWidth) + space : 0
    // Where the cards are, and all of them together, for a picture that goes through.
    readonly property alias cardX: card.x
    readonly property alias cardHeight: card.height
    readonly property alias sideX: aside.x
    readonly property alias beforeX: ahead.x
    readonly property real spanX: card.x - (position === "left" ? 0 : sideRoom * (beforeReveal + (position === "right" ? sideReveal : 0)))
    readonly property real spanWidth: card.width + sideRoom * (sideReveal + beforeReveal)
    default property alias content: holder.data
    property alias backdrop: behind.data // fills the card, under the content

    readonly property alias hovered: hover.hovered
    readonly property bool vertical: position === "left" || position === "right"
    readonly property int space: Theme.px(gap)

    function corner(top: bool, left: bool): real {
        const facing = position === "top" ? top : position === "bottom" ? !top : position === "left" ? left : !left;
        const atStart = vertical ? top : left;
        return Theme.radius(facing && (align === "center" || sideShown || beforeShown || (align === "start") === atStart) ? tight : round);
    }

    Behavior on reveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    Behavior on sideReveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    Behavior on beforeReveal {
        NumberAnimation {
            duration: Theme.quick
            easing.type: Easing.OutCubic
        }
    }

    visible: shown || reveal > 0
    color: "transparent"
    implicitWidth: card.width + sideRoom * 2 + (vertical ? space : 0)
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

        readonly property int after: root.sideShown ? root.sideRoom : 0
        readonly property int before: root.beforeShown ? root.sideRoom : 0
        readonly property real end: root.position === "right" ? root.width : card.x + card.width + after + (root.position === "left" ? before : 0)

        x: root.position === "left" ? 0 : card.x - before - (root.position === "right" ? after : 0)
        y: root.position === "top" ? 0 : card.y
        width: end - x
        height: card.height + (root.vertical ? 0 : root.space)
    }

    // On the window itself: rows in the card would hide the pointer from a sibling.
    HoverHandler {
        id: hover
    }

    Rectangle {
        id: card

        x: root.position === "left" ? root.space : root.position === "right" ? root.sideRoom * 2 : root.sideRoom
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

    SideCard {
        id: aside

        readonly property int away: Theme.px(12) * (1 - root.sideReveal)

        x: root.position === "right" ? card.x - root.sideRoom + away : card.x + card.width + root.space - away
        y: card.y
        width: Theme.px(root.sideWidth)
        height: card.height
        position: root.position
        reveal: root.sideReveal
        opacity: root.reveal * reveal
        round: root.round
        tight: root.tight
        padding: root.padding
    }

    SideCard {
        id: ahead

        readonly property int away: Theme.px(12) * (1 - root.beforeReveal)
        readonly property int past: root.sideRoom * root.sideReveal // the other card

        x: root.position === "left" ? card.x + card.width + root.space + past - away : card.x - root.sideRoom - (root.position === "right" ? past : 0) + away
        y: card.y
        width: Theme.px(root.sideWidth)
        height: card.height
        position: root.position
        reveal: root.beforeReveal
        opacity: root.reveal * reveal
        round: root.round
        tight: root.tight
        padding: root.padding
    }
}
