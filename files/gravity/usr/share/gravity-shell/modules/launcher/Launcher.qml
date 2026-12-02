import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.services

// App launcher (Mod+Space, or its button in the bar): the bar grows into a card, at the
// bar's start, middle or far end (Theme.launcherPosition), with a search field and the apps under it. Type to search (services/Apps.qml);
// results don't pop but glide: apps that stop matching fade out, new ones fade and rise in,
// and the rest slide to their new places while the card stretches to fit. Up/Down or Tab
// pick one, Enter or a click starts it, Esc or a click outside closes. A badge at the end of
// a row tells where the app comes from (Flatpak, AppImage, the distribution), as chosen in
// Settings > Launcher. With the frame bar style it can come out of any screen edge; from the
// bottom the search field sits against the edge with the best match just above it.
Scope {
    id: root

    readonly property bool open: Panels.launcher !== ""
    // Keeps the window up while the card goes away after closing.
    property bool shown: false
    // Screen it is on; kept while closing, when Panels.launcher is already empty.
    property string screenName: ""

    // The screen edge it grows out of; from below everything is upside down.
    readonly property string edge: Theme.launcherEdge
    readonly property bool fromBelow: edge === "bottom"

    // Size of a result and how many show before the list scrolls.
    readonly property int rowHeight: 56
    readonly property int maxRows: 7

    onOpenChanged: if (open) {
        screenName = Panels.launcher;
        shown = true;
    }

    LazyLoader {
        active: root.shown

        PanelWindow {
            id: win

            screen: Quickshell.screens.find(s => s.name === root.screenName) ?? Quickshell.screens[0]
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "gravity-launcher"
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            // Click-through while it goes away.
            mask: root.open ? openMask : passThrough
            BackgroundEffect.blurRegion: Theme.blur ? sheet.blurRegion : null

            Region {
                id: passThrough
            }

            // Everything but the bar, so a click on the bar reaches it.
            PanelMask {
                id: openMask

                window: win
            }

            property string query: ""
            // Where the mouse was last seen over a result, in window coordinates.
            property var pointer: null
            readonly property var results: Apps.search(query)

            // Back to the best match whenever the results change.
            onResultsChanged: Qt.callLater(() => {
                list.currentIndex = results.length > 0 ? 0 : -1;
                list.positionViewAtBeginning();
            })

            function launch(entry: var): void {
                if (!entry)
                    return;
                Apps.launch(entry);
                Panels.closeLauncher();
            }

            function move(by: int): void {
                if (list.count === 0)
                    return;
                list.currentIndex = (list.currentIndex + by + list.count) % list.count;
            }

            // As the system monitor: the bar's surface grows into the card (grow), and the
            // contents show in it once there is room (reveal).
            property real grow: 0
            property real reveal: 0

            Component.onCompleted: {
                enter.start();
                input.forceActiveFocus();
            }

            Connections {
                target: root

                function onOpenChanged(): void {
                    if (root.open) {
                        // Opened again while going away: start over with an empty search.
                        input.text = "";
                        input.forceActiveFocus();
                        leave.stop();
                        enter.start();
                    } else {
                        enter.stop();
                        leave.start();
                    }
                }
            }

            ParallelAnimation {
                id: enter

                NumberAnimation {
                    target: win
                    property: "grow"
                    to: 1
                    duration: 420
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.emphasized
                }
                SequentialAnimation {
                    PauseAnimation {
                        duration: 120
                    }
                    NumberAnimation {
                        target: win
                        property: "reveal"
                        to: 1
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                }
            }

            SequentialAnimation {
                id: leave

                ParallelAnimation {
                    NumberAnimation {
                        target: win
                        property: "reveal"
                        to: 0
                        duration: 120
                        easing.type: Easing.InQuad
                    }
                    SequentialAnimation {
                        PauseAnimation {
                            duration: 60
                        }
                        NumberAnimation {
                            target: win
                            property: "grow"
                            to: 0
                            duration: 280
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.depart
                        }
                    }
                }
                ScriptAction {
                    script: root.shown = false
                }
            }

            // Click anywhere else to close.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: Panels.closeLauncher()
            }

            // The list's height follows the number of results on a spring, so the card
            // stretches and shrinks smoothly (at least a row, for "No apps found").
            Spring {
                id: rows

                spec: "defaultSpatial"
                to: Math.max(1, Math.min(list.count, root.maxRows)) * root.rowHeight
            }

            BarSheet {
                id: sheet

                anchors.fill: parent
                // Against the bar's start or far end, or centred along it.
                edge: root.edge
                align: Theme.launcherPosition === "left" ? "barStart" : Theme.launcherPosition === "right" ? "barEnd" : "centre"
                at: length / 2
                fullWidth: 520
                fullHeight: 16 + search.height + 10 + rows.value + 12
                grow: win.grow

                Item {
                    id: content

                    anchors.fill: parent
                    opacity: win.reveal

                    transform: Translate {
                        y: (1 - win.reveal) * (root.fromBelow ? 10 : -10)
                    }

                    // --- the search field -------------------------------------------------
                    Rectangle {
                        id: search

                        x: 16
                        y: root.fromBelow ? list.y + list.height + 10 : 16
                        width: parent.width - 32
                        height: 50
                        radius: 25
                        color: Theme.deep
                        border.width: 2
                        border.color: Theme.gold

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.normal
                            }
                        }

                        Text {
                            id: glass

                            x: 18
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{f0349}"
                            color: Theme.gold
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: 20
                        }

                        TextInput {
                            id: input

                            anchors.left: glass.right
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 20
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.text
                            selectionColor: Theme.gold
                            selectedTextColor: Theme.goldInk
                            font.family: Theme.font
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            clip: true
                            focus: true
                            onTextChanged: win.query = text

                            Keys.onPressed: event => {
                                const ctrl = event.modifiers & Qt.ControlModifier;
                                if (event.key === Qt.Key_Escape) {
                                    Panels.closeLauncher();
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    win.launch(list.currentIndex >= 0 ? win.results[list.currentIndex] : null);
                                } else if (event.key === Qt.Key_Tab || (ctrl && (event.key === Qt.Key_N || event.key === Qt.Key_J))) {
                                    win.move(1);
                                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                                    // On screen: down goes down the list, whichever way it runs.
                                    win.move((event.key === Qt.Key_Down) !== root.fromBelow ? 1 : -1);
                                } else if (event.key === Qt.Key_Backtab || (ctrl && (event.key === Qt.Key_P || event.key === Qt.Key_K))) {
                                    win.move(-1);
                                } else if (event.key === Qt.Key_PageDown) {
                                    list.currentIndex = Math.min(list.count - 1, list.currentIndex + root.maxRows);
                                } else if (event.key === Qt.Key_PageUp) {
                                    list.currentIndex = Math.max(0, list.currentIndex - root.maxRows);
                                } else {
                                    return;
                                }
                                event.accepted = true;
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: input.text === ""
                                text: I18n.tr("Search apps")
                                color: Theme.textDim
                                font: input.font
                            }
                        }
                    }

                    // --- the results ------------------------------------------------------
                    ListView {
                        id: list

                        x: 10
                        y: root.fromBelow ? 12 : search.y + search.height + 10
                        width: parent.width - 20
                        height: rows.value
                        // From below, the best match is next to the search field.
                        verticalLayoutDirection: root.fromBelow ? ListView.BottomToTop : ListView.TopToBottom
                        // Shrinking keeps the top of the list in place; from below that would
                        // push the best match out of view under the search field.
                        onHeightChanged: if (root.fromBelow && currentIndex >= 0)
                            positionViewAtIndex(currentIndex, ListView.Contain)
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        currentIndex: 0
                        // Keeps the picked app in view, gliding there.
                        highlightFollowsCurrentItem: true
                        highlightMoveDuration: 200
                        highlightMoveVelocity: -1
                        highlightRangeMode: ListView.ApplyRange
                        preferredHighlightBegin: 0
                        preferredHighlightEnd: height

                        model: ScriptModel {
                            values: win.results
                        }

                        delegate: Item {
                            id: row

                            required property var modelData
                            required property int index
                            readonly property bool current: ListView.isCurrentItem
                            // Offset for coming in and going out, on top of where the list puts it.
                            property real lift: 0

                            width: list.width
                            height: root.rowHeight
                            transform: Translate {
                                y: row.lift
                            }

                            // The picked one's accent fill, part of the row so it moves and
                            // fades with it while the results rearrange.
                            Rectangle {
                                anchors.fill: parent
                                radius: 20
                                color: Theme.gold
                                opacity: row.current ? 1 : 0
                                scale: row.current ? 1 : 0.97

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Theme.fast
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Theme.normal
                                        easing.type: Easing.OutBack
                                    }
                                }
                            }

                            IconImage {
                                id: icon

                                x: 14
                                anchors.verticalCenter: parent.verticalCenter
                                implicitSize: 34
                                source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                                asynchronous: true
                                scale: row.current ? 1.08 : 1

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Theme.normal
                                        easing.type: Easing.OutBack
                                    }
                                }
                            }

                            Column {
                                anchors.left: icon.right
                                anchors.leftMargin: 14
                                anchors.right: badge.visible ? badge.left : parent.right
                                anchors.rightMargin: badge.visible ? 10 : 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Text {
                                    width: parent.width
                                    text: row.modelData.name
                                    elide: Text.ElideRight
                                    color: row.current ? Theme.goldInk : Theme.text
                                    font.family: Theme.font
                                    font.pixelSize: 14
                                    font.weight: Font.Bold

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.fast
                                        }
                                    }
                                }

                                Text {
                                    readonly property string about: row.modelData.genericName || row.modelData.comment

                                    visible: about !== "" && about !== row.modelData.name
                                    width: parent.width
                                    text: about
                                    elide: Text.ElideRight
                                    color: row.current ? Theme.goldInk : Theme.textDim
                                    opacity: row.current ? 0.8 : 1
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    font.weight: Font.Medium

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.fast
                                        }
                                    }
                                }
                            }

                            // Where it comes from: a small tonal pill with a logo and a word.
                            Rectangle {
                                id: badge

                                readonly property var info: Apps.badge(row.modelData.id)

                                visible: info !== null
                                anchors.right: parent.right
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: badgeRow.implicitWidth + 20
                                height: 24
                                radius: 12
                                color: row.current ? Qt.alpha(Theme.goldInk, 0.14) : Theme.dusk

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.fast
                                    }
                                }

                                Row {
                                    id: badgeRow

                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: badge.info?.icon ?? ""
                                        color: row.current ? Theme.goldInk : Theme.gold
                                        font.family: "Symbols Nerd Font"
                                        font.pixelSize: 13

                                        Behavior on color {
                                            ColorAnimation {
                                                duration: Theme.fast
                                            }
                                        }
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: badge.info?.label ?? ""
                                        color: row.current ? Theme.goldInk : Theme.textDim
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        font.weight: Font.Bold

                                        Behavior on color {
                                            ColorAnimation {
                                                duration: Theme.fast
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // Only when the mouse itself moves, not when a row slides
                                // under a mouse that stands still while typing (Qt reports
                                // that as a move too): compare where it is in the window.
                                onPositionChanged: mouse => {
                                    const p = mapToItem(null, mouse.x, mouse.y);
                                    const last = win.pointer;
                                    win.pointer = p;
                                    if (last && (Math.abs(p.x - last.x) > 1 || Math.abs(p.y - last.y) > 1))
                                        list.currentIndex = row.index;
                                }
                                onClicked: win.launch(row.modelData)
                            }
                        }

                        // On opening, the apps rise in one after another.
                        populate: Transition {
                            id: populate

                            SequentialAnimation {
                                PropertyAction {
                                    property: "opacity"
                                    value: 0
                                }
                                PauseAnimation {
                                    duration: Math.min(populate.ViewTransition.index, 8) * 25 + 120
                                }
                                ParallelAnimation {
                                    NumberAnimation {
                                        property: "opacity"
                                        to: 1
                                        duration: 260
                                        easing.type: Easing.OutCubic
                                    }
                                    NumberAnimation {
                                        property: "lift"
                                        from: 14
                                        to: 0
                                        duration: 380
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Theme.emphasized
                                    }
                                }
                            }
                        }

                        // A new match fades in, rising into its place.
                        add: Transition {
                            ParallelAnimation {
                                NumberAnimation {
                                    property: "opacity"
                                    from: 0
                                    to: 1
                                    duration: 240
                                    easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    property: "lift"
                                    from: 16
                                    to: 0
                                    duration: 360
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.emphasized
                                }
                                NumberAnimation {
                                    property: "scale"
                                    from: 0.96
                                    to: 1
                                    duration: 360
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.emphasized
                                }
                            }
                        }

                        // One that stops matching fades out, sinking a little.
                        remove: Transition {
                            ParallelAnimation {
                                NumberAnimation {
                                    property: "opacity"
                                    to: 0
                                    duration: 180
                                    easing.type: Easing.InQuad
                                }
                                NumberAnimation {
                                    property: "lift"
                                    to: 10
                                    duration: 220
                                    easing.type: Easing.InCubic
                                }
                                NumberAnimation {
                                    property: "scale"
                                    to: 0.96
                                    duration: 220
                                    easing.type: Easing.InCubic
                                }
                            }
                        }

                        // The rest glide up or down to their new places. Also finishes any
                        // coming in that was cut short, so nothing stays half faded.
                        displaced: Transition {
                            ParallelAnimation {
                                NumberAnimation {
                                    properties: "x,y"
                                    duration: 340
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.emphasized
                                }
                                NumberAnimation {
                                    property: "opacity"
                                    to: 1
                                    duration: 200
                                }
                                NumberAnimation {
                                    property: "lift"
                                    to: 0
                                    duration: 340
                                    easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    property: "scale"
                                    to: 1
                                    duration: 340
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        move: Transition {
                            ParallelAnimation {
                                NumberAnimation {
                                    properties: "x,y"
                                    duration: 340
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.emphasized
                                }
                                NumberAnimation {
                                    property: "opacity"
                                    to: 1
                                    duration: 200
                                }
                                NumberAnimation {
                                    property: "lift"
                                    to: 0
                                    duration: 340
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }

                    // Nothing found.
                    Text {
                        anchors.horizontalCenter: list.horizontalCenter
                        y: root.fromBelow ? list.y + list.height - (root.rowHeight + height) / 2 : list.y + (root.rowHeight - height) / 2
                        text: I18n.tr("No apps found")
                        color: Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        opacity: list.count === 0 && win.query !== "" ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.normal
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }
}
