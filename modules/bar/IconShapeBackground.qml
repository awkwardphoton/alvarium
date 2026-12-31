import QtQuick
import "../../assets/shapes"
import "../.."

Item {
    id: root
    property string shapeName: "circle"
    property color fillColor: Colors.primaryContainer
    property color strokeColor: Colors.outline
    property real strokeWidth: 0
    property real elevation: ElevationStyle.shelfIconLevel
    Behavior on elevation {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    property var fromOutline: []
    property var toOutline: []
    property real morph: 1
    property bool ready: false
    function outline(name) {
        const points = ShapeGeometry.outlines[name];
        if (!points) return Array.from({length: 256}, (_, i) => {
            const angle = -Math.PI / 2 + i * 2 * Math.PI / 256;
            return [Math.cos(angle), Math.sin(angle)];
        });
        const extent = Math.max(...points.map(p => Math.max(Math.abs(p[0]), Math.abs(p[1]))));
        return points.map(p => [p[0] / extent, p[1] / extent]);
    }
    function currentOutline() {
        return toOutline.map((p, i) => [
            fromOutline[i][0] * (1 - morph) + p[0] * morph,
            fromOutline[i][1] * (1 - morph) + p[1] * morph]);
    }
    onShapeNameChanged: {
        if (!ready) return;
        const previous = currentOutline();
        morphAnimation.stop();
        fromOutline = previous;
        toOutline = outline(shapeName);
        morph = 0;
        morphAnimation.start();
    }
    Component.onCompleted: {
        fromOutline = outline(shapeName);
        toOutline = fromOutline;
        ready = true;
        canvas.requestPaint();
    }
    onMorphChanged: canvas.requestPaint()
    NumberAnimation {
        id: morphAnimation
        target: root
        property: "morph"
        to: 1
        duration: Motion.duration(Motion.durationMedium2)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingEmphasizedDecelerate
    }
    ShapeElevation {
        anchors.fill: parent
        sourceItem: canvas
        level: root.elevation
    }
    Canvas {
        id: canvas
        anchors.centerIn: parent
        // Render at four times the display size and use mipmaps for downsampling.
        // Linear filtering alone only samples neighbouring pixels of the large mask.
        width: root.width * 4
        height: root.height * 4
        scale: 1 / 4
        antialiasing: true
        smooth: true
        layer.enabled: true
        layer.textureSize: Qt.size(Math.ceil(width), Math.ceil(height))
        layer.smooth: true
        layer.mipmap: true
        Connections {
            target: root
            function onFillColorChanged() { canvas.requestPaint(); }
            function onStrokeColorChanged() { canvas.requestPaint(); }
            function onStrokeWidthChanged() { canvas.requestPaint(); }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.beginPath();
            const points = root.ready ? root.currentOutline() : root.outline(root.shapeName);
            const radius = Math.max(0, (Math.min(width, height) - root.strokeWidth * 4 - 2) / 2);
            for (let i = 0; i < points.length; ++i) {
                const x = width / 2 + points[i][0] * radius;
                const y = height / 2 + points[i][1] * radius;
                if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
            }
            ctx.closePath();
            ctx.fillStyle = root.fillColor;
            ctx.fill();
            if (root.strokeWidth > 0) {
                ctx.lineWidth = root.strokeWidth * 4;
                ctx.strokeStyle = root.strokeColor;
                ctx.stroke();
            }
        }
    }
}
