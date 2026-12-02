import QtQuick
import qs.services

// The app launcher (Mod+Space, or its button in the bar): which edge it comes out of (with
// the frame), where along it, and whether it marks where each app comes from. Whether the
// bar has its button is on the Bar page.
Column {
    id: root

    required property var settings

    spacing: 22

    Choice {
        enabled: Theme.barStyle === "frame"
        label: I18n.tr("Opens from")
        description: Theme.barStyle === "frame" ? I18n.tr("The frame runs along every edge, so the launcher can come out of any of them.") : I18n.tr("Only with the Frame bar style; otherwise it comes out of the bar.")
        options: [
            { value: "", label: I18n.tr("Bar"), icon: "\u{f06fc}" },
            ...["top", "bottom", "left", "right"].filter(e => e !== Theme.barEdge).map(e => ({
                        value: e,
                        label: ({ top: I18n.tr("Top"), bottom: I18n.tr("Bottom"), left: I18n.tr("Left"), right: I18n.tr("Right") })[e],
                        icon: ({ top: "\u{f1513}", bottom: "\u{f10a9}", left: "\u{f10aa}", right: "\u{f10ab}" })[e]
                    }))
        ]
        value: Theme.launcherEdge === Theme.barEdge ? "" : Theme.launcherEdge
        onChosen: v => Config.set("launcherEdge", v)
    }

    Choice {
        label: I18n.tr("Position along the edge")
        description: I18n.tr("Its button stays at the start of the bar.")
        options: [
            { value: "left", label: Theme.launcherEdge === "left" || Theme.launcherEdge === "right" ? I18n.tr("Top") : I18n.tr("Left"), icon: "\u{f0262}" },
            { value: "center", label: I18n.tr("Centre"), icon: "\u{f0260}" },
            { value: "right", label: Theme.launcherEdge === "left" || Theme.launcherEdge === "right" ? I18n.tr("Bottom") : I18n.tr("Right"), icon: "\u{f0263}" }
        ]
        value: Theme.launcherPosition
        onChosen: v => Config.set("launcherPosition", v)
    }

    Section {
        title: I18n.tr("Search results")

        Toggle {
            label: I18n.tr("Package badges")
            description: I18n.tr("Where each app comes from: Flatpak, AppImage or %1.", Apps.osName || I18n.tr("the system"))
            checked: Config.launcherBadges
            onToggled: on => Config.set("launcherBadges", on)
        }
    }
}
