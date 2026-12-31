import QtQuick
import QtQuick.Shapes
import "../.."

// Alvarium's sign for AI-assisted content, built on the "1 + 1 = 3" principle:
// a translucent rounded square crosses a solid blue core, and where the two
// overlap the core lights up in a third, brighter hue. While the assistant is
// busy the square travels around the core, so the lit overlap moves with it;
// when the work stops it springs back to rest.
Item {
    id: root
    property real size: Units.dp(24)
    property string assistState: "idle"
    // Where the square sits at rest, in degrees from the core's centre;
    // -135 is the upper start corner.
    property real restAngle: Qt.application.layoutDirection === Qt.RightToLeft ? -45 : -135
    readonly property bool busy: AssistStyle.busy(assistState)
    readonly property color tail: AssistStyle.tailFor(assistState)
    readonly property color body: AssistStyle.bodyFor(assistState)
    readonly property color edge: AssistStyle.edgeFor(assistState)
    readonly property color layerColor: AssistStyle.layerFor(assistState)

    // The core and square are about the same size and overlap by a quarter.
    readonly property real coreSize: width * 0.62
    readonly property real squareSize: width * 0.58
    // Distance between the two centres.
    readonly property real offset: width * 0.36

    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    property real angle: restAngle
    RotationAnimation on angle {
        id: travel
        from: root.restAngle
        to: root.restAngle + 360
        duration: Math.max(1, AssistStyle.cycle("mark") / (root.assistState === "generating" ? 2 : 1))
        loops: Animation.Infinite
        running: root.busy && root.visible && !Motion.reducedMotion
    }
    Behavior on angle {
        enabled: !travel.running && !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(AssistStyle.settle.stiffness); damping: AssistStyle.settle.damping; epsilon: 0.1 }
    }
    Connections {
        target: travel
        function onRunningChanged() { if (!travel.running) root.angle = root.restAngle + Math.round((root.angle - root.restAngle) / 360) * 360; }
    }
    readonly property real radians: angle * Math.PI / 180
    readonly property real centreX: width / 2
    readonly property real centreY: height / 2
    // The square and core sit either side of the centre along the angle.
    readonly property real squareX: centreX + Math.cos(radians) * offset / 2
    readonly property real squareY: centreY + Math.sin(radians) * offset / 2
    readonly property real coreX: centreX - Math.cos(radians) * offset / 2
    readonly property real coreY: centreY - Math.sin(radians) * offset / 2

    // The translucent layer, behind.
    Rectangle {
        x: root.squareX - width / 2
        y: root.squareY - height / 2
        width: root.squareSize
        height: width
        radius: width * 0.22
        color: AssistStyle.fade(root.layerColor, AssistStyle.layerOpacity)
    }

    // The core, lit from the side the layer crosses: the third hue where the
    // two overlap, deepening into the core blue away from it.
    Shape {
        id: core
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // Anticipation before work starts, then the release spring.
        scale: root.busy ? 1 : 0.92
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(AssistStyle.release.stiffness); damping: AssistStyle.release.damping; epsilon: 0.001 }
        }
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: 0
            fillGradient: RadialGradient {
                centerX: root.coreX; centerY: root.coreY
                centerRadius: root.coreSize * 0.75
                focalX: root.coreX + (root.squareX - root.coreX) * 0.75
                focalY: root.coreY + (root.squareY - root.coreY) * 0.75
                focalRadius: root.coreSize * 0.04
                GradientStop { position: 0; color: root.edge }
                GradientStop { position: 0.1; color: root.edge }
                GradientStop { position: 0.3; color: root.body }
                GradientStop { position: 0.55; color: root.tail }
                GradientStop { position: 1; color: root.tail }
            }
            PathAngleArc {
                centerX: root.coreX; centerY: root.coreY
                radiusX: root.coreSize / 2; radiusY: root.coreSize / 2
                startAngle: 0; sweepAngle: 360
            }
        }
    }
}
