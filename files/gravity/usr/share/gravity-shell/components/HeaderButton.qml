import QtQuick
import qs.services

// A round tonal button with an icon, as at the end of the quick panel's top row.
Rectangle {
    id: button

    property string icon
    // How far the icon turns under the mouse.
    property real turn: 0

    signal clicked

    width: 40
    height: 40
    radius: 20
    color: buttonMouse.containsMouse ? Theme.hover(Theme.tonal, 1.25) : Theme.tonal

    Behavior on color {
        ColorAnimation {
            duration: Theme.fast
        }
    }

    Text {
        anchors.centerIn: parent
        text: button.icon
        color: Theme.tonalInk
        font.family: "Symbols Nerd Font"
        font.pixelSize: 20
        rotation: buttonMouse.containsMouse ? button.turn : 0

        Behavior on rotation {
            NumberAnimation {
                duration: Theme.normal
                easing.type: Easing.OutBack
            }
        }
    }

    MouseArea {
        id: buttonMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
