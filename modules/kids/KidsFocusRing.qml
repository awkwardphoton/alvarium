import QtQuick
import "../.."

// The thick sunny outline that shows what the keys or controller will open.
// Fill the item it rings; it grows into place around it.
Rectangle {
    id: root
    property bool shown: false
    property real itemRadius: 0
    property real gap: Units.dp(5)
    readonly property real spread: gap + KidsStyle.focusWidth
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    anchors.fill: parent
    anchors.margins: -spread
    radius: itemRadius + spread
    color: "transparent"
    border.width: KidsStyle.focusWidth
    border.color: KidsStyle.focus
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.94
    Behavior on opacity {
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    }
    Behavior on scale {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
    }
}
