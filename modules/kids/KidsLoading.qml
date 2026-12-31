import QtQuick
import QtQuick.Shapes
import "../.."

// The opening screen: coloured rings spinning at different speeds on warm
// paper while Kids Space finds its apps and videos.
Rectangle {
    id: root
    property bool shown: true
    readonly property var fade: Motion.fallback("slow", "effects", Motion.scheme)
    color: KidsStyle.paper
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity {
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    }
    // Swallows touches while it is up.
    MouseArea { anchors.fill: parent; enabled: root.shown }

    Item {
        id: rings
        anchors.centerIn: parent
        width: Units.dp(120)
        height: width
        scale: root.shown ? 1 : 1.6
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springSlowSpatialStiffness); damping: Motion.springSlowSpatialDamping; epsilon: 0.001 }
        }
        Repeater {
            // Each ring: radius, colour, arc start and sweep, seconds per turn (negative turns back).
            model: [
                {radius: 54, color: "#3CC8D8", start: 20, sweep: 120, turn: 2.6, width: 8},
                {radius: 54, color: "#3CC8D8", start: 200, sweep: 70, turn: 2.6, width: 8},
                {radius: 40, color: "#F0524A", start: 140, sweep: 100, turn: -1.9, width: 9},
                {radius: 40, color: "#7ED6A8", start: 320, sweep: 60, turn: -1.9, width: 9},
                {radius: 26, color: "#FF9F3C", start: 60, sweep: 150, turn: 1.4, width: 7},
                {radius: 14, color: "#B58CF0", start: 0, sweep: 200, turn: -1.1, width: 6}
            ]
            delegate: Shape {
                id: ring
                required property var modelData
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: ring.modelData.color
                    strokeWidth: Units.dp(ring.modelData.width)
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    PathAngleArc {
                        centerX: rings.width / 2; centerY: rings.height / 2
                        radiusX: Units.dp(ring.modelData.radius); radiusY: radiusX
                        startAngle: ring.modelData.start; sweepAngle: ring.modelData.sweep
                    }
                }
                RotationAnimation on rotation {
                    running: root.visible && !Motion.reducedMotion
                    from: 0; to: ring.modelData.turn > 0 ? 360 : -360
                    duration: Math.abs(ring.modelData.turn) * 1000
                    loops: Animation.Infinite
                }
            }
        }
        Repeater {
            model: [{angle: 0, color: "#F0524A", distance: 64}, {angle: 150, color: "#3CC8D8", distance: 66}, {angle: 250, color: "#FF9F3C", distance: 33}]
            delegate: Item {
                id: orbit
                required property var modelData
                anchors.fill: parent
                rotation: modelData.angle
                Rectangle {
                    width: Units.dp(9); height: width; radius: width / 2
                    color: orbit.modelData.color
                    x: parent.width / 2 + Units.dp(orbit.modelData.distance) - width / 2
                    y: parent.height / 2 - height / 2
                }
                RotationAnimation on rotation {
                    running: root.visible && !Motion.reducedMotion
                    from: orbit.modelData.angle; to: orbit.modelData.angle + 360
                    duration: 3200; loops: Animation.Infinite
                }
            }
        }
    }
}
