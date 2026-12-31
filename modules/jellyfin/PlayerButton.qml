import QtQuick
import "../.."
import "../../components" as UI

// A button along the bottom of JellyfinPlayer, ringed while the arrow keys are on it.
UI.AppBarIconButton {
    id: control
    required property var player
    readonly property bool ringed: player.activeFocus && player.zone === "buttons" && player.buttons[player.button] === control
    iconColor: player.foreground
    focusPolicy: Qt.NoFocus
    UI.FocusRing { shown: control.ringed; targetRadius: width / 2; border.color: UI.Theme.primary }
}
