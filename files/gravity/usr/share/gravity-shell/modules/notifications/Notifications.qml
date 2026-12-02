import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.components
import qs.services

// Notification daemon. Notifications come out of the corner where the bar's far end meets the
// screen edge: the surface there opens up diagonally and each one comes in out of the corner;
// when they expire or are dismissed they draw back into it and the surface closes up.
Scope {
    id: root

    NotificationServer {
        id: server

        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true

        onNotification: n => n.tracked = true
    }

    // Shown on the focused output only (niri), otherwise on the first screen: the bar grows
    // into a surface at its far end (as the quick panel does), flowing into the screen edge,
    // with the notifications in it, newest against the bar, and the shell's own popups
    // (services/Toasts.qml) closest to the bar. It stretches as they arrive and
    // shrinks as they leave, and tucks back into the bar while the quick panel, which opens
    // at the same end, is open on that screen.
    PanelWindow {
        id: win

        screen: Quickshell.screens.find(s => s.name === (Object.values(Niri.workspaces).find(w => w.is_focused)?.output ?? "")) ?? Quickshell.screens[0]
        visible: server.trackedNotifications.values.length > 0 || Toasts.items.length > 0
        color: "transparent"
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "gravity-notifications"
        // Only the surface takes clicks; the rest of the screen stays usable.
        mask: Region {
            item: sheet.card
        }
        BackgroundEffect.blurRegion: Theme.blur ? sheet.blurRegion : null

        readonly property int width_: 380
        readonly property bool tucked: Panels.quick !== "" && Panels.quick === screen?.name
        property real grow: tucked ? 0 : 1

        Behavior on grow {
            NumberAnimation {
                duration: 380
                easing.type: Easing.BezierSpline
                easing.bezierCurve: win.tucked ? Theme.depart : Theme.emphasized
            }
        }

        BarSheet {
            id: sheet

            anchors.fill: parent
            align: "barEnd"
            // Opens out of the corner where the bar meets the screen edge: with the first
            // notification it grows wider as it grows taller (and the other way round with
            // the last), so it comes out diagonally. Without a jump for the padding. Full
            // width by 48 px, no more than the shortest card (a toast is 72, a one-line
            // notification about 50), or a lone short card stays cut off on its inner side.
            fullWidth: win.width_ * Math.min(1, stack.height / 48)
            fullHeight: stack.height + Math.min(stack.height, 8)
            grow: win.grow

            // The shell's popups against the bar, the notifications after them (both newest
            // against the bar). Full width all along, held against the corner while the
            // surface opens.
            Item {
                id: stack

                readonly property bool fromBottom: Theme.barEdge === "bottom"

                x: Theme.barEdge === "left" ? 0 : sheet.fullWidth - width
                y: 4
                width: win.width_
                height: toasts.height + notes.height

                Column {
                    id: toasts

                    y: stack.fromBottom ? notes.height : 0
                    width: parent.width

                    Repeater {
                        model: ScriptModel {
                            values: stack.fromBottom ? [...Toasts.items] : [...Toasts.items].reverse()
                        }

                        ToastCard {
                            required property var modelData
                            required property int index

                            toast: modelData
                            first: index === 0 && (!stack.fromBottom || notes.height === 0)
                            width: toasts.width
                        }
                    }
                }

                Column {
                    id: notes

                    y: stack.fromBottom ? 0 : toasts.height
                    width: parent.width

                    Repeater {
                        model: ScriptModel {
                            // Newest against the bar: on top, or at the bottom under a bottom bar.
                            values: stack.fromBottom ? [...server.trackedNotifications.values] : [...server.trackedNotifications.values].reverse()
                        }

                        NotificationCard {
                            required property Notification modelData
                            required property int index

                            notification: modelData
                            first: index === 0 && (stack.fromBottom || toasts.height === 0)
                            width: notes.width
                        }
                    }
                }
            }
        }
    }
}
