import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import "../.."
import "../../components" as UI

// Sound Studio in a window of its own; Settings shows the same editor on its
// System sounds page.
Scope {
    id: root
    property alias view: view
    property alias window: window
    Controls.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(1240)
        height: Units.dp(820)
        minimumWidth: Units.dp(720)
        minimumHeight: Units.dp(620)
        title: "Sound Studio" + (view.dirty ? " •" : "")
        color: UI.Theme.surface
        header: UI.AppBar {
            title: "Sound Studio"
            subtitle: "The sound tokens, and how they sound"
            leadingIcon: "graphic_eq"
            leadingAccessibleName: "Sound Studio"
        }
        SoundStudioView {
            id: view
            anchors { fill: parent; margins: Units.dp(16); topMargin: Units.dp(8) }
        }
    }
}
