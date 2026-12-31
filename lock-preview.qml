import QtQuick
import Quickshell
import Quickshell.Io
import "modules/lock"

ShellRoot {
    id: root
    property var wallpapers: ({})
    Process {
        command: ["python3", Quickshell.shellPath("scripts/lock-wallpaper")]
        running: true
        stdout: StdioCollector { onStreamFinished: root.wallpapers = JSON.parse(text) }
    }
    FloatingWindow {
        id: window
        visible: true
        onVisibleChanged: if (!visible) Qt.quit()
        implicitWidth: 1280
        implicitHeight: 720
        color: "#1E1F23"
        title: "Alvarium lockscreen preview"
        LockContent {
            anchors.fill: parent
            preview: true
            wallpaper: root.wallpapers[window.screen.name] || Object.values(root.wallpapers)[0] || ""
        }
    }
}
