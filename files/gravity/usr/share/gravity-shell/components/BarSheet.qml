import QtQuick
import QtQuick.Effects
import Quickshell
import qs.services

// A panel that is the bar growing into the screen (the quick panel, the system monitor,
// tray menus), on whichever edge the bar is: a solid card against the bar's inner side,
// square where it meets the bar, with concave curves joining it to the bar. Fill a
// screen-sized window with it and put the contents in it; they keep their own size and
// are uncovered from the bar outwards as `grow` goes from 0 to 1. With the floating bar
// (Theme.barStyle) it is a separate card, rounded all round, Theme.gap under the bar.
// With the frame style it can also grow out of the frame along another screen edge (`edge`);
// "the bar" below then means that edge's band of the frame.
Item {
    id: root

    // Size of the contents, and of the card once fully grown.
    property real fullWidth
    property real fullHeight
    // 0 = just the bar, 1 = full size.
    property real grow: 1
    // Where along the bar it opens, in this item's x (or y on a side): the middle of the
    // card ("centre") or its far end ("end"); kept clear of the bar's ends. "barEnd" puts it
    // at the bar's far end (right, or bottom on a side), flowing into the screen edge there;
    // "barStart" at its start (left, or top on a side).
    property real at: 0
    property string align: "centre"
    // The item in the bar it opens out of (see SheetMotion): its middle along the bar, and its
    // length there.
    property real itemAt: align === "barStart" ? lo + itemSize / 2 : align === "barEnd" ? hi - itemSize / 2 : at
    property real itemSize: 80
    // Of the corners away from the bar.
    property real radius: 28

    default property alias content: inner.data
    readonly property Item card: card
    // What to blur behind it (Theme.blur): the card and the curves joining it to the bar.
    // For its window's BackgroundEffect.blurRegion; the sheet must fill that window.
    readonly property Region blurRegion: Region {
        item: card
        topLeftRadius: card.topLeftRadius
        topRightRadius: card.topRightRadius
        bottomLeftRadius: card.bottomLeftRadius
        bottomRightRadius: card.bottomRightRadius

        CornerRegion {
            corner: startCorner
        }
        CornerRegion {
            corner: endCorner
        }
        CornerRegion {
            corner: barEndCorner
        }
        CornerRegion {
            corner: barStartCorner
        }
    }

    // The screen edge it grows out of: the bar's, or with the frame any other.
    property string edge: Theme.barEdge
    readonly property bool alongBar: edge === Theme.barEdge
    readonly property bool vertical: edge === "left" || edge === "right"
    // How thick the bar (or the frame there) is.
    readonly property real bar: alongBar ? Theme.barSize : Theme.frameSize
    readonly property real corner: Theme.barCorner
    readonly property bool floating: Theme.barStyle === "floating" && alongBar
    // From the screen edge to the card's side toward the bar.
    readonly property real near: floating ? Theme.barOuter + Theme.gap : bar

    // Along the bar: its length, the card's length and where the card starts.
    readonly property real length: vertical ? (assumed?.height ?? height) : (assumed?.width ?? width)
    // Where the bar's ends are, as far as cards go: the frame, or the floating bar's ends.
    // On another edge, between the frame (or the bar) at its two ends.
    function across(side: string): real {
        return Theme.barEdge === side ? Theme.barSize : Theme.frameSize;
    }
    readonly property real lo: floating ? Theme.barInset : alongBar ? Theme.frameSize : across(vertical ? "top" : "left")
    readonly property real hi: length - (floating ? Theme.barInset : alongBar ? Theme.frameSize : across(vertical ? "bottom" : "right"))
    readonly property real span: vertical ? fullHeight : fullWidth
    readonly property real start: {
        if (align === "barEnd")
            return hi - span;
        if (align === "barStart")
            return lo;
        const margin = floating ? 0 : corner + Theme.gap;
        const want = align === "end" ? at - span : at - span / 2;
        return Math.max(lo + margin, Math.min(want, hi - margin - span));
    }

    // On the move (see SheetMotion): each side of the card is on a spring of its own to where
    // it belongs, or back to the item in the bar when `leaving`. They keep their speed when
    // that changes midway, also from one panel to the next. When another panel takes the card
    // over, this one follows it (`follow`) until its window goes.
    property bool sprung: false
    property bool leaving: false
    property Item follow: null
    // Still in the bar, waiting for `launch`.
    property bool hold: false
    // Changes in the contents' size are animated already, so the card goes along directly.
    property bool tracks: false
    // Size of the window, for as long as it doesn't have it yet.
    property var assumed: null
    // Back in the bar.
    signal landed

    // How far it is open, by its size away from the bar: the contents come in by this. A
    // panel taking over a taller card is there at once. Contents that grow later on don't
    // take it back.
    readonly property real progress: follow ? kept : leaving ? open : Math.max(peak, open)
    readonly property real open: hold ? 0 : restDepth > 0 ? Math.max(0, Math.min(1, depth / restDepth)) : 0
    property real peak: 0
    property real kept: 0

    // Sets it off, from another card (its outline()) or from the bar (null).
    function launch(from: var): void {
        const a = from ?? origin;
        peak = 0;
        leaving = false;
        for (const [spring, key] of [[beginSpring, "begin"], [endSpring, "end"], [depthSpring, "depth"]]) {
            spring.value = a[key];
            spring.velocity = from ? from.speed[key] : 0;
            spring.running = true;
        }
        hold = false;
    }

    // Material 3 Expressive's default spatial spring.
    Spring {
        id: beginSpring

        threshold: 0.2
        maxFrame: 0.025
        lands: root.leaving
        to: !root.sprung ? 0 : root.leaving ? root.origin.begin : root.restBegin
    }
    Spring {
        id: endSpring

        threshold: 0.2
        maxFrame: 0.025
        lands: root.leaving
        to: !root.sprung ? 0 : root.leaving ? root.origin.end : root.restEnd
    }
    Spring {
        id: depthSpring

        threshold: 0.2
        maxFrame: 0.025
        lands: root.leaving
        to: !root.sprung || root.leaving ? 0 : root.restDepth
        onValueChanged: if (!root.leaving && !root.follow && root.open > root.peak)
            root.peak = root.open
        onSettled: if (root.leaving)
            root.landed()
    }

    property real lastDepth: 0
    onRestDepthChanged: {
        if (tracks && sprung && !hold && !leaving)
            depthSpring.value += restDepth - lastDepth;
        lastDepth = restDepth;
    }

    // Whether the card itself is drawn, or just what is in it.
    property bool painted: true
    // Whether a frame with it has reached the screen.
    property bool presented: true

    // The card while it is still in the bar: as long as its item.
    readonly property var origin: {
        const size = Math.min(itemSize, span);
        const begin = Math.max(lo, Math.min(itemAt - size / 2, hi - size));
        return {
            begin: begin,
            end: begin + size,
            depth: 0
        };
    }

    function outline(): var {
        return {
            begin: begin,
            end: end,
            depth: depth,
            speed: {
                begin: beginSpring.velocity,
                end: endSpring.velocity,
                depth: depthSpring.velocity
            }
        };
    }

    // Where the card's two ends along the bar belong, and how far it reaches away from it.
    // Against the screen edge ("barStart", "barEnd")
    // they are a corner's size past it: as a card glides there it first touches the edge,
    // and the curve along the edge comes out over that last bit.
    readonly property real restBegin: start - (align === "barStart" && !floating ? corner : 0)
    readonly property real restEnd: start + span + (align === "barEnd" && !floating ? corner : 0)
    readonly property real restDepth: vertical ? fullWidth : fullHeight
    // And where they are now.
    readonly property real begin: follow ? follow.begin : !sprung ? restBegin : hold ? origin.begin : beginSpring.value
    readonly property real end: follow ? follow.end : !sprung ? restEnd : hold ? origin.end : endSpring.value
    readonly property real cardStart: Math.max(lo, begin)
    readonly property real cardSpan: Math.max(0, Math.min(hi, end) - cardStart)
    // Room between the card and the bar's ends, and how far it is past them.
    readonly property real startGap: Math.max(0, begin - lo)
    readonly property real endGap: Math.max(0, hi - end)
    readonly property real startOver: floating ? 0 : Math.max(0, Math.min(corner, lo - begin))
    readonly property real endOver: floating ? 0 : Math.max(0, Math.min(corner, end - hi))
    // Away from the bar: how far the card reaches now.
    readonly property real depth: follow ? follow.depth : !sprung ? restDepth * grow : hold ? 0 : Math.max(0, depthSpring.value)
    readonly property real radiusNow: follow ? follow.radiusNow : radius
    readonly property real cornerNow: corner * Math.min(1, depth / corner)

    // Rounding for the card's corner on the right and/or bottom of the screen: none where
    // it meets the bar, nor against the screen edge. Floating, all of them.
    function cornerRadius(right: bool, bottom: bool): real {
        const r = Math.min(radiusNow, depth / 2);
        if (floating)
            return r;
        const near = edge === "top" ? !bottom : edge === "bottom" ? bottom : edge === "left" ? !right : right;
        const high = vertical ? bottom : right;
        return near ? 0 : r * Math.min(1, (high ? endGap : startGap) / corner);
    }

    // Joins the card's start to the bar.
    EdgeCorner {
        id: startCorner

        visible: root.painted && !root.floating && size > 0
        u: root.cardStart - size
        v: root.bar
        size: Math.min(root.cornerNow, root.startGap)
        high: true
        fill: Theme.surface
        edge: root.edge
    }

    // Joins its far end to the bar.
    EdgeCorner {
        id: endCorner

        visible: root.painted && !root.floating && size > 0
        u: root.cardStart + root.cardSpan
        v: root.bar
        size: Math.min(root.cornerNow, root.endGap)
        fill: Theme.surface
        edge: root.edge
    }

    // At the bar's end: the curve there rides along on the card's outer edge.
    EdgeCorner {
        id: barEndCorner

        visible: root.painted && size > 0
        u: root.hi - size
        v: root.bar + root.depth
        size: root.endOver
        high: true
        fill: Theme.surface
        edge: root.edge
    }

    // At the bar's start, the same on the other side.
    EdgeCorner {
        id: barStartCorner

        visible: root.painted && size > 0
        u: root.lo
        v: root.bar + root.depth
        size: root.startOver
        fill: Theme.surface
        edge: root.edge
    }

    // Floating, a soft shadow like niri's windows have (not under a see-through card).
    RectangularShadow {
        visible: root.painted && root.floating && root.depth > 0 && !Theme.blur
        anchors.fill: card
        radius: card.topLeftRadius
        blur: 30
        offset.y: 5
        color: Qt.rgba(0, 0, 0, 0.3)
    }

    Rectangle {
        id: card

        x: root.edge === "left" ? root.near : root.edge === "right" ? root.width - root.near - width : root.cardStart
        y: root.edge === "top" ? root.near : root.edge === "bottom" ? root.height - root.near - height : root.cardStart
        width: root.vertical ? root.depth : root.cardSpan
        height: root.vertical ? root.cardSpan : root.depth
        topLeftRadius: root.cornerRadius(false, false)
        topRightRadius: root.cornerRadius(true, false)
        bottomLeftRadius: root.cornerRadius(false, true)
        bottomRightRadius: root.cornerRadius(true, true)
        color: root.painted ? Theme.surface : "transparent"
        clip: true

        // Clicks on the card itself don't close it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        // The contents, against the bar side as the card grows, and in the middle of a card
        // that is on its way from one place and size to another.
        Item {
            id: inner

            readonly property real along: (root.cardSpan - root.span) / 2

            x: root.edge === "right" ? card.width - width : root.vertical ? 0 : along
            y: root.edge === "bottom" ? card.height - height : root.vertical ? along : 0
            width: root.fullWidth
            height: root.fullHeight
        }
    }
}
