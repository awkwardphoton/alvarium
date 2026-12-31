import QtQuick
import QtQuick.Controls
import Quickshell
import "modules/colors"
import "components" as UI

ShellRoot {
    Window {
        id: window
        visible: true
        width: 1200
        height: 900
        minimumWidth: 900
        title: "Alvarium · Dynamic color reference"
        color: UI.Theme.surface
        onClosing: Qt.quit()
        ScrollView {
            id: scroll
            anchors.fill: parent
            anchors.margins: UI.Theme.contentPadding
            contentWidth: Math.max(1050, availableWidth)
            clip: true
            PalettePreview { width: Math.max(1050, scroll.availableWidth) }
        }
    }
}
