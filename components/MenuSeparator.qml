import QtQuick
import QtQuick.Controls as Controls
import ".."
Controls.MenuSeparator {
    id: root
    readonly property bool isMenuSeparator: true
    property string style: "divider" // divider, gap
    topPadding: style === "gap" ? 0 : Units.dp(8)
    bottomPadding: style === "gap" ? 0 : Units.dp(8)
    contentItem: Rectangle {
        implicitHeight: Units.dp(root.style === "gap" ? 2 : 1)
        color: root.style === "gap" ? "transparent" : Theme.outlineVariant
    }
}
