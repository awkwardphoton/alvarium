import QtQuick
import "../../components" as UI

// The wallpaper's right-click menu.
UI.Menu {
    signal widgetsRequested()
    signal editRequested()
    UI.MenuItem { text: "Widgets"; leadingIcon: "widgets"; onTriggered: widgetsRequested() }
    UI.MenuItem { text: "Edit widgets"; leadingIcon: "edit"; onTriggered: editRequested() }
}
