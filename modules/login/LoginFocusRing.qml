import QtQuick
import "styles"

// Keyboard focus ring for the login screen, matching components/FocusRing.qml
// (SDDM cannot load the shell's components): 3dp secondary, just outside the element.
Rectangle {
    objectName: "focusRing"
    property bool shown: false
    property real targetRadius: 0
    readonly property real outset: Units.dp(4)
    anchors.fill: parent
    anchors.margins: -outset
    radius: targetRadius + outset
    color: "transparent"
    border.width: Units.dp(3)
    border.color: Theme.secondary
    visible: shown
}
