import QtQuick
import "../.."

// A knitted surface in any color: rows of V-shaped stitches drawn once as soft
// highlights and shadows over a flat fill, so a new color needs no repaint.
Rectangle {
    id: root
    property real stitchWidth: Units.dp(16)
    property real rowHeight: Units.dp(12)
    readonly property bool painted: stitches.available && stitches.done
    color: "#ece6dd"

    Canvas {
        id: stitches
        property bool done: false
        anchors.fill: parent
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onWidthChanged: { done = false; requestPaint(); }
        onHeightChanged: { done = false; requestPaint(); }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = root.stitchWidth, r = root.rowHeight;
            // Each half of a stitch is a leaf leaning in towards the column's centre.
            function leaf(cx, cy, lean) {
                ctx.save();
                ctx.translate(cx, cy);
                ctx.rotate(lean);
                ctx.beginPath();
                ctx.ellipse(-w * 0.2, -r * 0.8, w * 0.4, r * 1.6);
                ctx.fillStyle = "rgba(255, 255, 255, 0.34)";
                ctx.fill();
                ctx.lineWidth = Math.max(1, w * 0.05);
                ctx.strokeStyle = "rgba(0, 0, 0, 0.13)";
                ctx.stroke();
                // A brighter ridge along the middle of the strand.
                ctx.beginPath();
                ctx.ellipse(-w * 0.07, -r * 0.55, w * 0.14, r * 1.1);
                ctx.fillStyle = "rgba(255, 255, 255, 0.28)";
                ctx.fill();
                ctx.restore();
            }
            for (let x = 0; x < width + w; x += w) {
                ctx.fillStyle = "rgba(0, 0, 0, 0.1)";
                ctx.fillRect(x - w * 0.04, 0, w * 0.08, height);
            }
            for (let y = -r; y < height + r; y += r) {
                for (let x = w / 2; x < width + w; x += w) {
                    leaf(x - w * 0.23, y + r * 0.5, -0.62);
                    leaf(x + w * 0.23, y + r * 0.5, 0.62);
                }
            }
            done = true;
        }
    }
}
