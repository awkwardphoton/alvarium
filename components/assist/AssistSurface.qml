import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../.."
import ".." as UI

// A container for AI-assisted content. The container itself stays neutral so
// the content leads; energy shows only while it helps. Its edge carries the
// assist gradient: it circles the container while the assistant thinks,
// sweeps in the writing direction while it generates, and recedes to a quiet
// edge once done. While the assistant listens or works, translucent light
// rises from the lower edge and breathes with the work.
Item {
    id: root
    default property alias content: body.data
    property string assistState: "done"
    property real radius: Units.md.sys.shape.corner.extraLarge
    property color color: UI.Theme.surfaceContainerLow
    property real padding: UI.Theme.contentPadding
    property alias spacing: body.spacing
    // Direction text flows in; the generating sweep follows it.
    readonly property real flowAngle: Qt.application.layoutDirection === Qt.RightToLeft ? 180 : 0

    readonly property bool thinking: assistState === "thinking"
    readonly property bool generating: assistState === "generating"
    readonly property var effects: Motion.fallback("default", "effects", Motion.scheme)

    // Looping values for each state, blended in and out by their weights so
    // switching states eases rather than jumps.
    property real spin: 0
    property real sweep: 0
    property real spinWeight: thinking ? 1 : 0
    property real sweepWeight: generating ? 1 : 0
    Behavior on spinWeight { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
    Behavior on sweepWeight { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
    NumberAnimation on spin {
        from: 0; to: 360; loops: Animation.Infinite
        duration: Math.max(1, AssistStyle.cycle("thinking"))
        running: root.spinWeight > 0 && root.visible && !Motion.reducedMotion
    }
    NumberAnimation on sweep {
        from: 0; to: 1.6; loops: Animation.Infinite
        duration: Math.max(1, AssistStyle.cycle("generating"))
        running: root.sweepWeight > 0 && root.visible && !Motion.reducedMotion
        easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut
    }
    readonly property real edgeAngle: flowAngle + spinWeight * spin
    readonly property real edgePosition: 1 + sweepWeight * (sweep - 1)
    readonly property real edgeOpacity: ({idle: 0, listening: 1, thinking: 1, generating: 1, done: 0.3, error: 1})[assistState] ?? 0
    // How much of the rising light a state shows: none at rest or once done.
    readonly property real washLevel: ({listening: 1, thinking: 1, generating: 0.6, error: 0.5})[assistState] ?? 0
    property real breath: 0
    SequentialAnimation on breath {
        loops: Animation.Infinite
        running: root.thinking && root.visible && !Motion.reducedMotion
        NumberAnimation { from: 0; to: 1; duration: Math.max(1, AssistStyle.cycle("thinking") / 2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut }
        NumberAnimation { from: 1; to: 0; duration: Math.max(1, AssistStyle.cycle("thinking") / 2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardInOut }
    }

    implicitWidth: body.implicitWidth + 2 * padding
    implicitHeight: body.implicitHeight + 2 * padding

    AssistGradient {
        id: glowSource
        anchors.fill: parent
        radius: root.radius
        angle: root.edgeAngle
        position: root.edgePosition
        tailLength: 0.6
        assistState: root.assistState
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: glowSource
        source: glowSource
        blurEnabled: true
        blur: 1
        blurMax: Math.round(AssistStyle.glowBlur)
        opacity: AssistStyle.glow(root.assistState)
        Behavior on opacity { NumberAnimation { duration: Motion.fallback("slow", "effects", Motion.scheme).duration } }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.color
    }

    // Light rising from the lower edge, in translucent layers: the high-
    // luminance edge colour at the bottom shifting through violet as it fades.
    Rectangle {
        id: wash
        anchors.fill: parent
        radius: root.radius
        readonly property real reach: AssistStyle.washReach * (0.85 + 0.15 * root.breath)
        opacity: AssistStyle.washOpacity * root.washLevel
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Motion.fallback("slow", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.fallback("slow", "effects", Motion.scheme).curve } }
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1 - wash.reach; color: "transparent" }
            GradientStop { position: 1 - wash.reach * 0.45; color: AssistStyle.fade(AssistStyle.bodyFor(root.assistState), 0.45) }
            GradientStop { position: 1; color: AssistStyle.edgeFor(root.assistState) }
        }
    }

    AssistGradient {
        anchors.fill: parent
        radius: root.radius
        outline: true
        angle: root.edgeAngle
        position: root.edgePosition
        tailLength: root.generating ? 0.6 : 1
        assistState: root.assistState
        opacity: root.edgeOpacity
        Behavior on opacity { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Spacing.space150
    }
}
