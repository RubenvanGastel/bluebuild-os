pragma Singleton

import QtQuick
import Quickshell

// Short status popups from the shell itself, e.g. the power mode after Mod+P. They show in
// the same corner as notifications (modules/notifications) but are not notifications: they
// don't go through the notification server and are never kept, so a notification history
// won't see them. One per key: showing a key that is already up updates it in place.
//   Toasts.show("power-profile", "\u{f05d1}", I18n.tr("Power mode"), I18n.tr("Balanced"))
Singleton {
    id: root

    // The popups up now (Toast objects), oldest first.
    property var items: []

    // Seconds a popup stays when left alone.
    readonly property real lifetime: 2.5

    function show(key: string, icon: string, title: string, body: string): void {
        const old = items.find(t => t.key === key && !t.leaving);
        if (old) {
            old.icon = icon;
            old.title = title;
            old.body = body;
            old.updated();
            return;
        }
        items = [...items, toast.createObject(root, {
                key: key,
                icon: icon,
                title: title,
                body: body
            })];
    }

    // Called by its card once it has gone.
    function remove(t: Toast): void {
        items = items.filter(i => i !== t);
        t.destroy();
    }

    Component {
        id: toast

        Toast {}
    }

    component Toast: QtObject {
        property string key
        property string icon
        property string title
        property string body
        // Set by its card while it goes away; a new show() for the key starts a new one.
        property bool leaving: false

        // Shown again with new text: the card starts its time over and pulses.
        signal updated
    }
}
