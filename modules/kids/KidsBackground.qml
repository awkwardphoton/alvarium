import QtQuick
import "../.."

// Night-blue backdrop: soft wavy contour lines and slowly rising dots.
Rectangle {
    id: root
    color: KidsStyle.night
    clip: true

    Canvas {
        id: lines
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const context = getContext("2d");
            context.reset();
            context.strokeStyle = KidsStyle.nightLine;
            context.lineCap = "round";
            const count = Math.max(6, Math.round(width / Units.dp(110)));
            const step = width / count;
            for (let line = 0; line <= count; line++) {
                // Fixed pseudo-random wobble per line, so a resize keeps the pattern.
                const seed = Math.sin(line * 12.9898) * 43758.5453;
                const wobble = (seed - Math.floor(seed)) * step * 0.6 + step * 0.2;
                const phase = line * 1.7;
                context.lineWidth = Units.dp(line % 3 === 1 ? 5 : 2.5);
                context.beginPath();
                for (let y = -10; y <= height + 10; y += 12) {
                    const x = line * step + Math.sin(y / height * Math.PI * 2.2 + phase) * wobble;
                    if (y === -10) context.moveTo(x, y); else context.lineTo(x, y);
                }
                context.stroke();
            }
        }
    }

    Repeater {
        model: 26
        delegate: Rectangle {
            id: dot
            required property int index
            readonly property real seed: Math.abs(Math.sin(index * 78.233) * 43758.5453) % 1
            readonly property real seed2: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1
            width: Units.dp(4 + seed * 10)
            height: width
            radius: width / 2
            color: KidsStyle.nightDot
            x: seed2 * root.width
            property real rise: 0
            y: (seed * root.height - rise + root.height * 2) % (root.height + Units.dp(20)) - Units.dp(10)
            opacity: 0.45 + seed2 * 0.5
            NumberAnimation on rise {
                running: !Motion.reducedMotion && root.visible
                from: 0; to: root.height + Units.dp(20)
                duration: 60000 + dot.seed * 60000
                loops: Animation.Infinite
            }
        }
    }
}
