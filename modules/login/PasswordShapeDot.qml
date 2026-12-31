import QtQuick
import "tokens"

Canvas {
    id: root
    property QtObject motion: Motion
    property real unitScale: 1
    function dp(value) { return Math.round(value * unitScale); }
    property string shapeName: "triangle"
    property int revision: 0
    property real growth: 0.25
    property real morph: 0
    property color dotColor: "#F5EFF7"
    width: root.dp(14)
    height: root.dp(20)
    antialiasing: true
    function freeze() { animation.stop(); }
    function animate() {
        animation.stop();
        if (root.motion.reducedMotion) { morph = 1; growth = 1; return; }
        growth = 0.25; morph = 0; animation.start();
    }
    Component.onCompleted: animate()
    onRevisionChanged: animate()
    onGrowthChanged: requestPaint()
    onMorphChanged: {
        if (morph > 0) growth = 1.5 - 0.5 * Math.min(1, morph);
        requestPaint();
    }
    onShapeNameChanged: requestPaint()
    onDotColorChanged: requestPaint()
    SequentialAnimation {
        id: animation
        NumberAnimation {
            target: root; property: "growth"; to: 1.5; duration: root.motion.duration(root.motion.durationMedium1)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.motion.easingEmphasizedDecelerate
        }
        SpringAnimation {
            target: root; property: "morph"; to: 1
            spring: root.motion.qtSpring(root.motion.springFastSpatialStiffness)
            damping: root.motion.springFastSpatialDamping
        }
    }
    onPaint: {
        const context = getContext("2d");
        context.clearRect(0, 0, width, height);
        const points = ShapeGeometry.outlines[shapeName] || ShapeGeometry.outlines.triangle;
        const radius = root.dp(4) * growth;
        context.beginPath();
        for (let i = 0; i < points.length; ++i) {
            // Match each vertex to the circle at its own angle, avoiding a twist
            // that collapses the shape before the circle grows back out.
            const angle = Math.atan2(points[i][1], points[i][0]);
            const x = width / 2 + radius * (points[i][0] * (1 - morph) + Math.cos(angle) * morph);
            const y = height / 2 + radius * (points[i][1] * (1 - morph) + Math.sin(angle) * morph);
            if (i === 0) context.moveTo(x, y); else context.lineTo(x, y);
        }
        context.closePath(); context.fillStyle = dotColor; context.fill();
    }
}
