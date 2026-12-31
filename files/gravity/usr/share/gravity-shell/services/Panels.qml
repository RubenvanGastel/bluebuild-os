pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Which popup panels are open.
// `gravity-shell ipc call quickPanel toggle` opens the quick panel on the focused screen,
// `... monitor toggle` the system monitor, `... battery toggle` the battery panel, `... media
// toggle` the media panel, `... launcher toggle` the app launcher (Mod+Space).
Singleton {
    id: root

    // The SheetMotion of the panel opened last (null once its window is gone). The next one
    // takes its card over, so close the others before opening one.
    property QtObject sheetMotion: null

    // Output the quick panel is open on; "" = closed.
    property string quick: ""
    // The status pill it opens out of: its middle along the bar and its length.
    property real quickAt: 1e6
    property real quickSize: 80
    property var quickAnchors: ({})

    function setQuickAnchor(output: string, place: point): void {
        quickAnchors[output] = place;
    }

    function toggleQuick(output: string): void {
        if (quick === output) {
            closeQuick();
            return;
        }
        closeTray();
        closeMonitor();
        closeBattery();
        closeMedia();
        closeLauncher();
        quickAt = quickAnchors[output]?.x ?? 1e6;
        quickSize = quickAnchors[output]?.y || 80;
        quick = output;
    }

    function closeQuick(): void {
        quick = "";
    }

    // The open tray menu: output, the app's menu (QsMenuHandle) and where along the bar its
    // far end (right, or bottom along a side) goes, in screen coordinates. trayOutput "" =
    // closed.
    property string trayOutput: ""
    property var trayMenu: null
    property real trayAt: 0

    function openTray(output: string, menu: var, at: real): void {
        closeQuick();
        closeMonitor();
        closeBattery();
        closeMedia();
        closeLauncher();
        trayMenu = menu;
        trayAt = at;
        trayOutput = output;
    }

    function closeTray(): void {
        trayOutput = "";
    }

    // The system monitor panel: output ("" = closed) and where along the bar it centres,
    // on its pill (each bar tells where that is on its
    // output, and how long the pill is: the panel opens out of it).
    property string monitor: ""
    property real monitorAt: 0
    property real monitorSize: 80
    property var monitorAnchors: ({})

    function setMonitorAnchor(output: string, place: point): void {
        monitorAnchors[output] = place;
    }

    function toggleMonitor(output: string): void {
        if (monitor === output) {
            closeMonitor();
            return;
        }
        closeQuick();
        closeTray();
        closeBattery();
        closeMedia();
        closeLauncher();
        // Unknown (no bar there yet, or the pill is hidden): at the far end, kept clear of
        // the screen edge.
        monitorAt = monitorAnchors[output]?.x ?? 1e6;
        monitorSize = monitorAnchors[output]?.y || 80;
        monitor = output;
    }

    function closeMonitor(): void {
        monitor = "";
    }

    // The battery panel, as the system monitor: output ("" = closed) and where along the
    // bar it centres, on the battery pill.
    property string battery: ""
    property real batteryAt: 0
    property real batterySize: 80
    property var batteryAnchors: ({})

    function setBatteryAnchor(output: string, place: point): void {
        batteryAnchors[output] = place;
    }

    function toggleBattery(output: string): void {
        if (battery === output) {
            closeBattery();
            return;
        }
        closeQuick();
        closeTray();
        closeMonitor();
        closeMedia();
        closeLauncher();
        batteryAt = batteryAnchors[output]?.x ?? 1e6;
        batterySize = batteryAnchors[output]?.y || 80;
        battery = output;
    }

    function closeBattery(): void {
        battery = "";
    }

    // The media panel, as the system monitor: output ("" = closed) and where along the bar
    // it centres, on the visualiser pill beside the clock.
    property string media: ""
    property real mediaAt: 0
    property real mediaSize: 80
    property var mediaAnchors: ({})

    function setMediaAnchor(output: string, place: point): void {
        mediaAnchors[output] = place;
    }

    function toggleMedia(output: string): void {
        if (media === output) {
            closeMedia();
            return;
        }
        closeQuick();
        closeTray();
        closeMonitor();
        closeBattery();
        closeLauncher();
        // Without the pill: just past the middle of the bar, where it would be.
        mediaAt = mediaAnchors[output]?.x ?? -1;
        mediaSize = mediaAnchors[output]?.y || 80;
        media = output;
    }

    function closeMedia(): void {
        media = "";
    }

    // `gravity-shell ipc call media toggle`, on the focused screen.
    IpcHandler {
        target: "media"

        function toggle(): void {
            root.toggleMedia(Object.values(Niri.workspaces).find(w => w.is_focused)?.output ?? Quickshell.screens[0]?.name ?? "");
        }
    }

    // The app launcher, growing out of the start of the bar: output it is open on; "" =
    // closed.
    property string launcher: ""

    function toggleLauncher(output: string): void {
        if (launcher === output) {
            closeLauncher();
            return;
        }
        closeQuick();
        closeTray();
        closeMonitor();
        closeBattery();
        closeMedia();
        launcher = output;
    }

    function closeLauncher(): void {
        launcher = "";
    }

    function closeAll(): void {
        closeQuick();
        closeTray();
        closeMonitor();
        closeBattery();
        closeMedia();
        closeLauncher();
    }

    // `gravity-shell ipc call launcher toggle` (Mod+Space), on the focused screen.
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggleLauncher(Object.values(Niri.workspaces).find(w => w.is_focused)?.output ?? Quickshell.screens[0]?.name ?? "");
        }

        function close(): void {
            root.closeLauncher();
        }
    }

    // Asks the settings card to open, on a page ("" = the one it was on last).
    signal settingsRequested(string page)

    function openSettings(page: string): void {
        settingsRequested(page);
    }

    // Asks the session menu to open on an output.
    signal sessionRequested(string output)

    function openSession(output: string): void {
        sessionRequested(output);
    }

    IpcHandler {
        target: "quickPanel"

        function toggle(): void {
            root.toggleQuick(Object.values(Niri.workspaces).find(w => w.is_focused)?.output ?? Quickshell.screens[0]?.name ?? "");
        }

        // Output it is open on; empty when closed.
        function get(): string {
            return root.quick;
        }
    }

    // `gravity-shell ipc call monitor toggle` (Mod+M), on the focused screen.
    IpcHandler {
        target: "monitor"

        function toggle(): void {
            root.toggleMonitor(Object.values(Niri.workspaces).find(w => w.is_focused)?.output ?? Quickshell.screens[0]?.name ?? "");
        }
    }

    // `gravity-shell ipc call battery toggle`, on the focused screen.
    IpcHandler {
        target: "battery"

        function toggle(): void {
            root.toggleBattery(Object.values(Niri.workspaces).find(w => w.is_focused)?.output ?? Quickshell.screens[0]?.name ?? "");
        }
    }
}
