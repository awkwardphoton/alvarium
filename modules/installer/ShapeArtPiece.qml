import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import "../.."
import "../../components" as UI

// One shape in a ShapeArt illustration: filled or outlined, placed by
// fractions of the illustration's box. It springs in when it appears and
// then drifts and turns a little, unless motion is reduced.
Item {
    id: root
    property var spec: ({})
    property int order: 0
    property real box: 100
    property bool animate: true
    readonly property real size: (spec.size || 0.3) * box
    readonly property color tone: spec.color === "primary" ? UI.Theme.primary
        : spec.color === "tertiary" ? UI.Theme.tertiaryContainer
        : spec.color === "secondary" ? UI.Theme.secondaryContainer
        : spec.color === "dark" ? UI.Theme.onSurfaceVariant
        : spec.color === "outline" ? UI.Theme.outline
        : UI.Theme.primaryContainer
    // Drift: a slow wobble around the resting place.
    property real phase: 0
    readonly property real driftX: Math.sin(phase + order * 1.7) * box * 0.012
    readonly property real driftY: Math.cos(phase * 0.8 + order * 2.3) * box * 0.016

    x: (spec.x || 0.5) * box - size / 2 + driftX
    y: (spec.y || 0.5) * box - size / 2 + driftY
    width: size
    height: size
    rotation: (spec.rotation || 0) + Math.sin(phase * 0.6 + order) * (spec.spin === undefined ? 6 : spec.spin)
    opacity: 0
    scale: 0.6

    Component.onCompleted: entrance.start()
    SequentialAnimation {
        id: entrance
        PauseAnimation { duration: Motion.reducedMotion ? 0 : root.order * Motion.durationShort3 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; to: 1; duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects }
            NumberAnimation { target: root; property: "scale"; to: 1; duration: Motion.reducedMotion ? 0 : Motion.durationLong2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        }
    }
    FrameAnimation {
        running: root.animate && root.visible && !Motion.reducedMotion
        onTriggered: root.phase += Math.min(frameTime, 1 / 30) * (root.spec.speed || 0.5)
    }

    ControlsImpl.ColorImage {
        anchors.fill: parent
        visible: !root.spec.outline
        source: visible ? Qt.resolvedUrl("../../assets/shapes/" + (root.spec.shape || "circle") + ".svg") : ""
        sourceSize: Qt.size(Math.ceil(root.size * 2), Math.ceil(root.size * 2))
        fillMode: Image.PreserveAspectFit
        color: root.tone
        smooth: true
    }
    ShapeOutline {
        anchors.fill: parent
        visible: !!root.spec.outline
        shape: root.spec.shape || "circle"
        color: root.spec.color === "primary" ? UI.Theme.primary : UI.Theme.outline
        lineWidth: Math.max(Units.dp(1.5), root.box * 0.006)
    }
}
