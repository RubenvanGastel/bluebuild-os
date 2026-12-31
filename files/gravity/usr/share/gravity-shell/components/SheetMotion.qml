import QtQuick
import qs.services

// Opens and closes a BarSheet: the card springs out of its item in the bar, both along the
// bar and away from it, and the contents come in as it grows; closing is the reverse.
// When another panel is open on the same screen edge (or still closing), it doesn't go back
// into the bar first: this one takes over its card as it is, at the speed it has, and that
// springs into this panel's place and size.
// Each panel has its own window, so for that moment there are two cards in exactly the same
// place: the old one stays to be seen until the new window is up and has its card drawn.
// After the panels of Mandara (github.com/linuxmobile/mandara).
Item {
    id: root

    required property BarSheet panel
    // Output the panel is open on; "" = closed.
    required property string output
    // Whether it takes over another panel's card, and lets others take over its own. Off for
    // a panel far from the others: that closes and opens by itself.
    property bool shared: true

    // Opacity of the contents as a whole.
    readonly property real reveal: smooth((panel.progress - 0.25) / 0.45)
    // The output, kept while closing.
    property string lastOutput: ""
    // Whether another panel took over the card.
    property bool handedOver: false
    // About to open, but the window isn't on the screen yet.
    property bool waiting: false
    // Has the card, but not yet the window size to draw it at.
    readonly property bool sized: panel.assumed === null || (panel.width === panel.assumed.width && panel.height === panel.assumed.height)

    // Opened again while it was still going away.
    signal reopened
    // Closed and out of sight: the window can go.
    signal gone

    function smooth(t: real): real {
        const x = Math.max(0, Math.min(1, t));
        return x * x * (3 - 2 * x);
    }

    // The contents' blocks come in one after the other: opacity of the `i`th, and how far it
    // still is below its place.
    function shown(i: int): real {
        const start = Math.min(0.3 + i * 0.05, 0.7);
        return smooth((panel.progress - start) / (1 - start));
    }
    function rise(i: int): real {
        return (1 - shown(i)) * 10;
    }

    // Opening waits until everything in the window is there (the springs set themselves up).
    property bool created: false

    Component.onCompleted: {
        panel.sprung = true;
        panel.hold = true;
        Qt.callLater(() => {
            created = true;
            if (output !== "")
                open(true);
            else
                gone();
        });
    }

    onOutputChanged: {
        if (!created)
            return;
        if (output === "") {
            close();
        } else {
            const again = lastOutput !== "";
            open(false);
            if (again)
                reopened();
        }
    }

    function open(fresh: bool): void {
        lastOutput = output;
        const prev = Panels.sheetMotion;
        Panels.sheetMotion = root;
        if (prev && prev !== root && shared && prev.shared && prev.lastOutput === output && prev.panel.edge === panel.edge && prev.panel.depth > 0) {
            const from = prev.panel.outline();
            if (fresh) {
                panel.painted = panel.presented = false;
                panel.assumed = {
                    width: prev.panel.width,
                    height: prev.panel.height
                };
            }
            handedOver = false;
            panel.follow = null;
            panel.launch(from);
            prev.handOver(panel);
            if (sized)
                draw();
        } else if (fresh) {
            waiting = true;
        } else if (handedOver) {
            handedOver = false;
            panel.follow = null;
            panel.launch(null);
        } else {
            // Turns round where it is.
            panel.leaving = false;
        }
    }

    function start(): void {
        waiting = false;
        panel.launch(null);
    }

    function close(): void {
        if (waiting)
            start();
        panel.peak = 0;
        panel.leaving = true;
    }

    // `to` takes the card over: follow it until it is drawn there.
    function handOver(to: Item): void {
        waiting = false;
        handedOver = true;
        panel.kept = panel.progress;
        panel.follow = to;
    }

    Connections {
        target: root.panel

        function onLanded(): void {
            if (!root.handedOver)
                root.gone();
        }
    }

    // Opening from the bar, the first frame is out: nothing of the move gets lost.
    Connections {
        target: root.Window.window
        enabled: root.waiting

        function onFrameSwapped(): void {
            if (root.waiting)
                root.start();
        }
    }

    onSizedChanged: if (sized && !panel.painted)
        Qt.callLater(root.draw)

    // In case no frame comes, or the size never matches.
    Timer {
        interval: 300
        running: root.waiting || !root.panel.painted
        onTriggered: {
            if (root.waiting)
                root.start();
            root.draw();
        }
    }

    // Draws the card here too, over the old one.
    function draw(): void {
        panel.assumed = null;
        if (panel.painted)
            return;
        panel.painted = true;
        frames = 0;
        root.Window.window?.update();
    }

    // Two frames on, one with the card in it is out for certain (the first may have been
    // under way already).
    property int frames: 0

    Connections {
        target: root.Window.window
        enabled: root.panel.painted && !root.panel.presented

        function onFrameSwapped(): void {
            if (++root.frames >= 2)
                root.panel.presented = true;
            else
                root.Window.window.update();
        }
    }

    // In case no frames come at all (the screen is off).
    Timer {
        interval: 1000
        running: root.panel.painted && !root.panel.presented
        onTriggered: root.panel.presented = true
    }

    // The old card goes once the new one is on the screen, so there is no gap.
    Timer {
        interval: 40
        running: root.handedOver && (root.panel.follow?.presented ?? true)
        onTriggered: root.gone()
    }
}
