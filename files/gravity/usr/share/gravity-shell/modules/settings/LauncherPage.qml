import QtQuick
import qs.services

// The app launcher (Mod+Space, or its button in the bar): where along the bar it opens and
// whether it marks where each app comes from. Whether the bar has its button is on the Bar
// page.
Column {
    id: root

    required property var settings

    spacing: 22

    Choice {
        label: I18n.tr("Where it opens")
        description: I18n.tr("Along the bar. Its button stays at the start.")
        options: [
            { value: "left", label: Theme.barVertical ? I18n.tr("Top") : I18n.tr("Left"), icon: "\u{f0262}" },
            { value: "center", label: I18n.tr("Centre"), icon: "\u{f0260}" },
            { value: "right", label: Theme.barVertical ? I18n.tr("Bottom") : I18n.tr("Right"), icon: "\u{f0263}" }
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
