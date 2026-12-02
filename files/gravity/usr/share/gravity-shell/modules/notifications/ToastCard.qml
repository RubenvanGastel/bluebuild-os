import QtQuick
import qs.components
import qs.services

// A shell popup (services/Toasts.qml) in the notifications' corner surface: an accent icon,
// a title and a line of text. It comes out of the corner and draws back into it like a
// NotificationCard, stays Toasts.lifetime seconds (longer while hovered), pulses when
// updated in place, and goes on a click.
Item {
    id: card

    required property var toast
    // Not the one against the bar: a divider above it.
    property bool first: true

    property bool leaving: false
    // How far it has opened (its height) and how faded it is, as NotificationCard.
    property real shown: 0
    property real fade: 1
    readonly property string edge: Theme.barEdge

    readonly property real full: 72
    implicitHeight: full * shown
    height: implicitHeight
    clip: shown < 1

    Component.onCompleted: arrive.start()

    function leave(): void {
        if (leaving)
            return;
        leaving = true;
        toast.leaving = true;
        arrive.stop();
        go.start();
    }

    Connections {
        target: card.toast

        function onUpdated(): void {
            life.restart();
            pulse.kick(4);
        }
    }

    ParallelAnimation {
        id: arrive

        NumberAnimation {
            target: card
            property: "shown"
            to: 1
            duration: 420
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.emphasized
        }
        SequentialAnimation {
            PauseAnimation {
                duration: 60
            }
            NumberAnimation {
                target: card
                property: "fade"
                to: 0
                duration: 320
                easing.type: Easing.OutCubic
            }
        }
    }

    SequentialAnimation {
        id: go

        NumberAnimation {
            target: card
            property: "fade"
            to: 1
            duration: 240
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: card
            property: "shown"
            to: 0
            duration: 320
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.emphasized
        }
        ScriptAction {
            script: Toasts.remove(card.toast)
        }
    }

    Timer {
        id: life

        running: !hover.hovered && !card.leaving
        interval: Toasts.lifetime * 1000
        onTriggered: card.leave()
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: card.leave()
    }

    Spring {
        id: pulse

        spec: "fastSpatial"
        to: 0
    }

    // Between it and the one above.
    Rectangle {
        visible: !card.first
        x: 20
        width: parent.width - 40
        height: 1
        color: Theme.dusk
        opacity: card.shown
    }

    // As a NotificationCard's: in diagonally out of the corner, and back.
    Item {
        id: content

        readonly property real away: (1 - card.shown) + (card.leaving ? 0.5 * card.fade : 0)
        readonly property int dx: card.edge === "left" ? -1 : 1
        readonly property int dy: card.edge === "top" ? -1 : 1

        width: parent.width
        height: card.full
        x: dx * away * 56
        y: dy * away * 32
        scale: 1 - 0.08 * away
        transformOrigin: card.edge === "top" ? (dx > 0 ? Item.TopRight : Item.TopLeft) : (dx > 0 ? Item.BottomRight : Item.BottomLeft)
        opacity: 1 - card.fade

        // The icon in an accent circle; it swells for a moment when updated.
        Rectangle {
            id: badge

            x: 18
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: Theme.gold
            scale: 1 + pulse.value

            Behavior on color {
                ColorAnimation {
                    duration: Theme.normal
                }
            }

            Text {
                anchors.centerIn: parent
                text: card.toast.icon
                color: Theme.goldInk
                font.family: "Symbols Nerd Font"
                font.pixelSize: 20
            }
        }

        Column {
            anchors.left: badge.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: card.toast.title
                elide: Text.ElideRight
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Bold
            }

            Text {
                width: parent.width
                text: card.toast.body
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 15
                font.weight: Font.Bold
            }
        }
    }
}
