import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."
import "../../components" as UI

// A small independent surface keeps feedback visible after its originating
// panel closes, without taking keyboard focus or blocking the desktop.
PanelWindow {
    id:root
    screen:Quickshell.screens[0] ?? null
    property bool presenting: false
    visible:presenting
    anchors { bottom:true }
    margins.bottom:Units.shelfHeight+Units.dp(8)
    implicitWidth:Math.min(Units.dp(560), (screen?.width ?? Units.dp(560))-Units.dp(32))
    implicitHeight:snackbar.implicitHeight+Units.dp(16)
    color:"transparent"
    exclusionMode:ExclusionMode.Ignore
    WlrLayershell.namespace:"alvarium-snackbar"
    WlrLayershell.layer:WlrLayer.Overlay
    WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
    Connections {
        target:KDEConnect
        function onFeedback(text) {
            root.presenting=true;
            Qt.callLater(() => snackbar.show(text));
        }
    }
    Connections {
        target:IdleControl
        function onFeedback(text) {
            root.presenting=true;
            Qt.callLater(() => snackbar.show(text));
        }
    }
    UI.Snackbar {
        id:snackbar
        parent:root.contentItem
        x:0; y:0
        width:root.width
        showClose:true
        onClosed: Qt.callLater(() => { if(!snackbar.visible && snackbar.queue.length===0) root.presenting=false; })
    }
}
