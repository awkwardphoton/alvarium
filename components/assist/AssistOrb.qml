import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../.."
import ".." as UI

// The assistant's presence. At rest it is a calm circle of light; while it
// thinks or generates the circle becomes a morphing Material shape with the
// light turning inside it; while it listens, radial ripples spread outward.
// Its glow follows the state's light density.
Item {
    id: root
    property real size: Units.dp(96)
    property string assistState: "idle"
    readonly property bool busy: AssistStyle.busy(assistState)
    readonly property bool morphing: assistState === "thinking" || assistState === "generating"
    readonly property bool moving: visible && !Motion.reducedMotion
    readonly property var effects: Motion.fallback("default", "effects", Motion.scheme)
    readonly property color tail: AssistStyle.tailFor(assistState)
    readonly property color body: AssistStyle.bodyFor(assistState)
    readonly property color edge: AssistStyle.edgeFor(assistState)
    // 0 shows the circle, 1 the morphing shape.
    // At rest the orb breathes slowly, showing the assistant is there.
    property real pulse: 0
    SequentialAnimation on pulse {
        loops: Animation.Infinite
        running: AssistStyle.pulses(root.assistState) && root.moving
        onRunningChanged: if (!running) settlePulse.restart()
        NumberAnimation { from: 0; to: 1; duration: Math.max(1, AssistStyle.cycle("idle") / 2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut }
        NumberAnimation { from: 1; to: 0; duration: Math.max(1, AssistStyle.cycle("idle") / 2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut }
    }
    NumberAnimation { id: settlePulse; target: root; property: "pulse"; to: 0; duration: root.effects.duration }
    readonly property real breathScale: 1 + 0.035 * pulse
    property real shapeWeight: morphing ? 1 : 0
    Behavior on shapeWeight { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }

    implicitWidth: size
    implicitHeight: size
    Accessible.role: Accessible.Animation
    Accessible.name: ({idle: "Assistant ready", listening: "Assistant listening", thinking: "Assistant thinking",
        generating: "Assistant writing", done: "Assistant finished", error: "Assistant ran into a problem"})[assistState] ?? ""

    // Listening: filled radial ripples, bright at their rim, spreading outward.
    Repeater {
        model: 3
        delegate: Shape {
            id: ripple
            required property int index
            anchors.centerIn: parent
            width: root.width
            height: width
            opacity: 0
            visible: rippling.running
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: ripple.width / 2; centerY: ripple.height / 2; centerRadius: ripple.width / 2
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0.55; color: AssistStyle.fade(root.tail, 0) }
                    GradientStop { position: 0.94; color: AssistStyle.fade(root.body, AssistStyle.bodyOpacity) }
                    GradientStop { position: 0.985; color: root.edge }
                    GradientStop { position: 1; color: AssistStyle.fade(root.edge, 0) }
                }
                PathAngleArc {
                    centerX: ripple.width / 2; centerY: ripple.height / 2
                    radiusX: ripple.width / 2; radiusY: ripple.height / 2
                    startAngle: 0; sweepAngle: 360
                }
            }
            SequentialAnimation {
                id: rippling
                running: root.moving && root.assistState === "listening"
                loops: Animation.Infinite
                PauseAnimation { duration: ripple.index * AssistStyle.cycle("listening") / 3 }
                ParallelAnimation {
                    NumberAnimation { target: ripple; property: "scale"; from: 0.9; to: 1.7; duration: AssistStyle.cycle("listening"); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
                    NumberAnimation { target: ripple; property: "opacity"; from: 0.9; to: 0; duration: AssistStyle.cycle("listening"); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardDecelerate }
                }
                PauseAnimation { duration: (2 - ripple.index) * AssistStyle.cycle("listening") / 3 }
            }
        }
    }

    // The silhouette: a circle at rest, a morphing Material shape at work.
    // It stays visible, hidden by its texture, so the shape keeps painting
    // and animating.
    Item {
        id: silhouette
        anchors.fill: parent
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.86
            height: width
            radius: width / 2
            color: "white"
            opacity: 1 - root.shapeWeight
        }
        UI.LoadingIndicator {
            anchors.centerIn: parent
            diameter: parent.width
            color: "white"
            running: root.morphing && root.moving
            opacity: root.shapeWeight
        }
    }

    ShaderEffectSource {
        id: silhouetteTexture
        anchors.fill: silhouette
        sourceItem: silhouette
        hideSource: true
        visible: false
    }

    // Light inside the silhouette: a lavender glint near the edge spreading
    // through violet into blue. It turns while the assistant works.
    Item {
        id: light
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Shape {
            id: lightShape
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            RotationAnimation on rotation {
                from: 0; to: 360; loops: Animation.Infinite
                duration: Math.max(1, AssistStyle.cycle(root.assistState === "generating" ? "generating" : "thinking"))
                running: root.morphing && root.moving
            }
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: lightShape.width / 2; centerY: lightShape.height / 2; centerRadius: lightShape.width * 0.62
                    focalX: lightShape.width * 0.72; focalY: lightShape.height * 0.28; focalRadius: lightShape.width * 0.02
                    GradientStop { position: 0; color: root.edge }
                    GradientStop { position: 0.3; color: root.body }
                    GradientStop { position: 1; color: root.tail }
                }
                PathRectangle { width: lightShape.width; height: lightShape.height }
            }
        }
    }

    // Glow in the silhouette's shape, as strong as the state is dense.
    MultiEffect {
        anchors.fill: silhouette
        source: silhouetteTexture
        colorization: 1
        colorizationColor: root.body
        blurEnabled: true
        blur: 1
        blurMax: Math.round(AssistStyle.glowBlur)
        opacity: AssistStyle.glow(root.assistState) * (1 + 1.2 * root.pulse)
        scale: root.breathScale
        Behavior on opacity { enabled: !root.pulse; NumberAnimation { duration: Motion.fallback("slow", "effects", Motion.scheme).duration } }
    }

    MultiEffect {
        id: body
        transform: Scale { origin.x: root.width / 2; origin.y: root.height / 2; xScale: root.breathScale; yScale: root.breathScale }
        anchors.fill: light
        source: light
        maskEnabled: true
        maskSource: silhouetteTexture
        maskThresholdMin: 0.4
        maskSpreadAtMin: 0.2
    }

    // Starting work gathers in briefly, then releases.
    onBusyChanged: if (busy && !Motion.reducedMotion) release.restart()
    SequentialAnimation {
        id: release
        NumberAnimation { target: body; property: "scale"; to: AssistStyle.anticipationScale; duration: AssistStyle.anticipationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
        SpringAnimation { target: body; property: "scale"; to: 1; spring: Motion.qtSpring(AssistStyle.release.stiffness); damping: AssistStyle.release.damping; epsilon: 0.001 }
    }
}
