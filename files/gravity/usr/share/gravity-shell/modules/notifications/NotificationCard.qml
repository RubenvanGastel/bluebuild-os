import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.services

// One notification in the surface growing out of the bar (Notifications.qml).
Item {
    id: card

    required property Notification notification

    readonly property bool critical: notification.urgency === NotificationUrgency.Critical
    // The "default" action is what clicking the notification itself does (e.g. focus the
    // app); it has no label and is not drawn as a button. The rest are buttons.
    readonly property var defaultAction: notification.actions.find(a => a.identifier === "default") ?? null
    readonly property var buttons: notification.actions.filter(a => a.identifier !== "default" && a.text !== "")
    // Seconds; the sender's timeout if it gave one, else 6s. Critical ones stay.
    readonly property real lifetime: notification.expireTimeout > 0 ? notification.expireTimeout : 6
    property bool leaving: false
    // Not the newest: a divider above it separates it from the one before.
    property bool first: true

    // How far it has opened (its height, 0 to 1), and how faded it is (0 = fully there).
    property real shown: 0
    property real fade: 1
    // The edge the bar is on, which it comes out of.
    readonly property string edge: Theme.barEdge

    readonly property real full: body.implicitHeight + 28
    implicitHeight: full * shown
    height: implicitHeight
    clip: shown < 1

    Component.onCompleted: arrive.start()

    // Room opens up in the surface and it comes out of the corner into it, fading in.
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

    // Leaving: it fades, drawing back toward the corner (quicker when dismissed), then the
    // surface closes up where it was.
    function leave(dismissed: bool): void {
        if (leaving)
            return;
        leaving = true;
        arrive.stop();
        fallAnim.dismissed = dismissed;
        fallAnim.start();
    }

    // An action button: slide out first and invoke at the end, since invoking removes the
    // notification at once. Resident notifications stay after an action, so they don't move.
    function invoke(action: NotificationAction): void {
        if (leaving)
            return;
        if (notification.resident) {
            action.invoke();
            return;
        }
        fallAnim.action = action;
        leave(true);
    }

    SequentialAnimation {
        id: fallAnim

        property bool dismissed: false
        property NotificationAction action: null

        NumberAnimation {
            target: card
            property: "fade"
            to: 1
            duration: fallAnim.dismissed ? 180 : 280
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
            script: {
                if (fallAnim.action)
                    fallAnim.action.invoke();
                else if (fallAnim.dismissed)
                    card.notification.dismiss();
                else
                    card.notification.expire();
            }
        }
    }

    Timer {
        running: !card.critical && !hover.hovered && !card.leaving
        interval: card.lifetime * 1000
        onTriggered: card.leave(false)
    }

    HoverHandler {
        id: hover
    }

    // Between it and the newer one above.
    Rectangle {
        visible: !card.first
        x: 20
        width: parent.width - 40
        height: 1
        color: Theme.dusk
        opacity: card.shown
    }

    // Everything else. It comes in diagonally out of the corner the surface sits in (where the
    // bar meets the screen edge) and draws back toward it when it leaves.
    Item {
        id: content

        width: parent.width
        height: card.full
        // How far it is toward the corner: on the way in, and drawing back on the way out.
        readonly property real away: (1 - card.shown) + (card.leaving ? 0.5 * card.fade : 0)
        // The corner the surface sits in: at the bar's far end, against the screen edge.
        readonly property int dx: card.edge === "left" ? -1 : 1
        readonly property int dy: card.edge === "top" ? -1 : 1

        x: dx * away * 56
        y: dy * away * 32
        scale: 1 - 0.08 * away
        transformOrigin: card.edge === "top" ? (dx > 0 ? Item.TopRight : Item.TopLeft) : (dx > 0 ? Item.BottomRight : Item.BottomLeft)
        opacity: 1 - card.fade

        // Critical ones: an error-coloured stripe along their side.
        Rectangle {
            visible: card.critical
            x: 6
            y: 14
            width: 4
            height: parent.height - 28
            radius: 2
            color: Theme.rose
        }

    RowLayout {
        id: body

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        anchors.topMargin: 14
        spacing: 12

        Item {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignTop
            visible: icon.status === Image.Ready || image.status === Image.Ready

            IconImage {
                id: icon

                anchors.fill: parent
                visible: image.status !== Image.Ready
                source: card.notification.appIcon !== "" ? Quickshell.iconPath(card.notification.appIcon, true) : ""
                asynchronous: true
            }

            ClippingRectangle {
                anchors.fill: parent
                radius: 12
                color: "transparent"
                visible: image.status === Image.Ready

                Image {
                    id: image

                    anchors.fill: parent
                    source: card.notification.image
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: card.notification.appName
                    color: card.critical ? Theme.rose : Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                // Close: a round tonal button; flicks the card away.
                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 12
                    color: closeMouse.containsMouse ? Theme.tonal : Theme.dusk

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.fast
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: closeMouse.containsMouse ? Theme.tonalInk : Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.leave(true)
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: card.notification.summary
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 15
                font.weight: Font.Bold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.notification.body
                textFormat: Text.StyledText
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Medium
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing: 8
                visible: card.buttons.length > 0

                Repeater {
                    model: card.buttons

                    // The first action is the main one: accent pill; the rest are tonal.
                    Rectangle {
                        id: action

                        required property NotificationAction modelData
                        required property int index
                        readonly property bool primary: index === 0

                        width: label.implicitWidth + 28
                        height: 32
                        radius: height / 2
                        color: primary ? (actionMouse.containsMouse ? Theme.hover(Theme.gold, 1.12) : Theme.gold) : (actionMouse.containsMouse ? Theme.hover(Theme.tonal, 1.25) : Theme.tonal)

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.fast
                            }
                        }

                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: action.modelData.text
                            color: action.primary ? Theme.goldInk : Theme.tonalInk
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: card.invoke(action.modelData)
                        }
                    }
                }
            }
        }
    }

    }

    // Clicking the card body runs its default action if it has one (and dismisses it);
    // the buttons and the close button above take priority.
    TapHandler {
        onTapped: {
            if (card.defaultAction)
                card.invoke(card.defaultAction);
            else
                card.leave(true);
        }
    }
}
