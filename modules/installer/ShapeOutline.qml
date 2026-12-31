import QtQuick
import "../.."
import "../../assets/shapes"

// One Material shape drawn as an outline, for the installer's illustrations.
Canvas {
    id: root
    property string shape: "circle"
    property color color: "black"
    property real lineWidth: Units.dp(2)
    antialiasing: true
    onShapeChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        const points = ShapeGeometry.outlines[ShapeGeometry.aliases[shape] || shape];
        if (!points) return;
        const extent = Math.max(...points.map(p => Math.hypot(p[0], p[1])));
        const radius = Math.min(width, height) / 2 - lineWidth;
        ctx.strokeStyle = color;
        ctx.lineWidth = lineWidth;
        ctx.lineJoin = "round";
        ctx.beginPath();
        for (let i = 0; i < points.length; ++i) {
            const x = width / 2 + points[i][0] / extent * radius;
            const y = height / 2 + points[i][1] / extent * radius;
            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
        }
        ctx.closePath();
        ctx.stroke();
    }
}
