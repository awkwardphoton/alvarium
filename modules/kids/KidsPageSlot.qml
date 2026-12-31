import QtQuick
import "../.."

// One page of Kids Space. The current page fades in and springs into place
// from the side it was reached from; the others slide away and hide.
Item {
    id: root
    property int index: 0
    property int current: 0
    readonly property bool shown: index === current
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    anchors.fill: parent
    visible: opacity > 0
    opacity: shown ? 1 : 0
    enabled: shown
    z: shown ? 1 : 0
    transform: Translate {
        x: Math.max(-1, Math.min(1, root.index - root.current)) * Units.dp(120)
        Behavior on x {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.25 }
        }
    }
    Behavior on opacity {
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    }
}
