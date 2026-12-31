import QtQuick
import ".."

// Shows and hides its content with Material motion: an opacity fade on the
// effects curve and a scale on the spatial spring. Bind `shown` rather than
// `visible`; the item hides once the fade has finished.
Item {
    id: root
    property bool shown: false
    property real hiddenScale: 0.9
    // Motion speed: "fast", "default" or "slow".
    property string speed: "default"
    readonly property var fade: Motion.fallback(speed, "effects", Motion.scheme)
    readonly property var spring: Motion.md.sys.motion.spring[speed].spatial
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: shown ? 1 : hiddenScale
    Behavior on opacity {
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    }
    Behavior on scale {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.001 }
    }
}
