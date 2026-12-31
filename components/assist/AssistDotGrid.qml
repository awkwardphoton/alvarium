import QtQuick
import "../.."
import ".." as UI

// The dot grid: a faint grid of dots behind assisted moments that show the
// screen or a gesture, such as the magic pointer's intro. The canvas the
// assistant draws on. It fades toward the edges (`falloff`, 0 for an even
// grid) so whatever is drawn over it leads. Spacing, size and strength come
// from the assist tokens (AssistStyle.dot*).
Canvas {
    id: root
    property color color: UI.Theme.onSurfaceVariant
    property real spacing: AssistStyle.dotSpacing
    property real dotSize: AssistStyle.dotSize
    property real strength: AssistStyle.dotOpacity
    property real falloff: AssistStyle.dotFalloff
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onColorChanged: requestPaint()
    onSpacingChanged: requestPaint()
    onStrengthChanged: requestPaint()
    onFalloffChanged: requestPaint()
    onPaint: {
        const context = getContext("2d");
        context.reset();
        context.fillStyle = color;
        for (let y = spacing / 2; y < height; y += spacing) {
            for (let x = spacing / 2; x < width; x += spacing) {
                const dx = (x / width - 0.5) * 2, dy = (y / height - 0.5) * 2;
                // An ellipse wider than tall, so wide grids keep their sides.
                const fade = falloff > 0 ? Math.max(0, 1 - falloff * Math.sqrt(dx * dx * 0.7 + dy * dy) / 0.7) : 1;
                if (fade <= 0) continue;
                context.globalAlpha = strength * fade;
                context.beginPath();
                context.arc(x, y, dotSize, 0, Math.PI * 2);
                context.fill();
            }
        }
    }
}
