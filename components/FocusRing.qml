import ".."
import QtQuick

// Material keyboard focus indicator: a 3dp secondary ring just outside the
// focused element. Bind `shown` to visualFocus so pointer focus never shows it,
// and fill the element the ring should follow (by default the parent).
Rectangle {
    objectName: "focusRing"
    property bool shown: false
    // The corner radius of the element the ring surrounds.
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
