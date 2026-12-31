import QtQuick
import "../.."
import ".."

Item {
    id: root
    property real auraScale: 2.5
    property real driftSpeed: 0.05
    property real auraOpacity: 0.75
    // The veil is a neutral, slightly tinted inverse of the surface: milky
    // over dark content, smoky over light. colorB drifts in across the field.
    property color colorA: Theme.inverseSurface
    property color colorB: colorA
    // Transparent lets the content behind show through the thin patches.
    property color colorBg: "transparent"
    // Each sparkle is a pale core inside a tinted halo; the fixed role stays
    // light in both schemes, so the core reads as a glint on either surface.
    property color sparkleColor: Theme.primary
    property color sparkleCoreColor: Theme.primaryFixed
    // 0 hides the twinkles; 1 is full strength.
    property real sparkleAmount: 0
    // Radius of one point of light, in logical pixels.
    property real sparkleSize: Units.dp(2)
    property bool running: true
    // Blooms the field in from its densest cores and dissolves it back out.
    property bool shown: true
    // How far the bloom has progressed, 0 to 1; zero once fully dissolved.
    readonly property real intensity: fog.uIntensity

    // The parent defines the extent; there is no preferred background size.
    ShaderEffect {
        id: fog
        anchors.fill: parent
        property vector2d uResolution: Qt.vector2d(Math.max(1, width), Math.max(1, height))
        property color uColorA: root.colorA
        property color uColorB: root.colorB
        property color uColorBg: root.colorBg
        property color uSparkleColor: root.sparkleColor
        property color uSparkleCoreColor: root.sparkleCoreColor
        property real uAuraScale: Math.max(0.01, root.auraScale)
        property real uAuraOpacity: Math.max(0, Math.min(1, root.auraOpacity))
        property real uSparkleAmount: Math.max(0, Math.min(1, root.sparkleAmount))
        property real uSparkleSize: Math.max(0.5, root.sparkleSize)
        property real uIntensity: root.shown ? 1 : 0
        property real uTime: 0
        fragmentShader: Qt.resolvedUrl("shaders/ambient-loading.frag.qsb")

        Behavior on uIntensity {
            NumberAnimation {
                // Slower than a standard fade so the bloom reads as growth.
                duration: Motion.duration(Motion.durationExtraLong2)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingEmphasizedDecelerate
            }
        }

        NumberAnimation on uTime {
            from: 0
            to: 2 * Math.PI
            // A periodic noise domain makes the loop seamless, including velocity.
            duration: Motion.durationExtraLong4 * 2 * Math.PI / Math.max(0.0001, Math.abs(root.driftSpeed))
            loops: Animation.Infinite
            running: root.running && fog.uIntensity > 0 && root.visible && root.enabled && !Motion.reducedMotion && root.driftSpeed !== 0
            easing.type: Easing.Linear
        }
    }
}
