import QtQuick
import Quickshell
import qs.services

// Input mask for a panel window that fills the screen and closes on a click outside its
// card: the whole window except the bar's strip, so clicks on the bar still reach it. That
// way another pill in the bar opens its panel in one click (closing this one), instead of
// the first click only closing this panel. `window` is the panel's window.
Region {
    id: root

    required property var window

    readonly property real w: window?.width ?? 0
    readonly property real h: window?.height ?? 0

    x: 0
    y: 0
    width: w
    height: h

    // Where BarSurface draws the strip.
    Region {
        intersection: Intersection.Subtract
        x: Theme.barEdge === "right" ? root.w - Theme.barInset - Theme.barSize : Theme.barInset
        y: Theme.barEdge === "bottom" ? root.h - Theme.barInset - Theme.barSize : Theme.barInset
        width: Theme.barVertical ? Theme.barSize : root.w - 2 * Theme.barInset
        height: Theme.barVertical ? root.h - 2 * Theme.barInset : Theme.barSize
    }
}
