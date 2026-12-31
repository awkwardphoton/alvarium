import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import "../.."

Text {
    text: Hyprland.focusedWindow?.title ?? ""
    color: Colors.onSurface
    elide: Text.ElideRight
    Layout.maximumWidth: 400
}
