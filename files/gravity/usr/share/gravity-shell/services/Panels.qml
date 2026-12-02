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

    // Output the quick panel is open on; "" = closed.
    property string quick: ""
    // Height the open quick panel takes below a top bar, so notifications can go under it.
    property real quickHeight: 0

    function toggleQuick(output: string): void {
        quick = quick === output ? "" : output;
        if (quick !== "") {
            closeTray();
            closeMonitor();
            closeBattery();
            closeMedia();
            closeLauncher();
        }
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
    // on its pill (each bar tells where that is on its output).
    property string monitor: ""
    property real monitorAt: 0
    property var monitorAnchors: ({})

    function setMonitorAnchor(output: string, at: real): void {
        monitorAnchors[output] = at;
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
        monitorAt = monitorAnchors[output] ?? 1e6;
        monitor = output;
    }

    function closeMonitor(): void {
        monitor = "";
    }

    // The battery panel, as the system monitor: output ("" = closed) and where along the
    // bar it centres, on the battery pill.
    property string battery: ""
    property real batteryAt: 0
    property var batteryAnchors: ({})

    function setBatteryAnchor(output: string, at: real): void {
        batteryAnchors[output] = at;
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
        batteryAt = batteryAnchors[output] ?? 1e6;
        battery = output;
    }

    function closeBattery(): void {
        battery = "";
    }

    // The media panel, as the system monitor: output ("" = closed) and where along the bar
    // it centres, on the visualiser pill beside the clock.
    property string media: ""
    property real mediaAt: 0
    property var mediaAnchors: ({})

    function setMediaAnchor(output: string, at: real): void {
        mediaAnchors[output] = at;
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
        mediaAt = mediaAnchors[output] ?? -1;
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
