import QtQuick
import QtQuick.Effects
import "../.."
import "../../components/assist" as Assist

// The intro card's hero: the magic pointer drawing a quick squiggle across a
// faint dot grid, leaving a soft blue trail that fades from its tail. Where it
// stops, its sparkle pops and "Ask about this" appears, as when the real
// pointer wakes; then the trail fades and it goes again. Under reduced motion
// it shows the finished stroke, still.
Item {
    id: root
    property bool running: visible
    readonly property bool moving: running && !Motion.reducedMotion
    implicitHeight: 220

    // How far along the squiggle the pointer is (0–1), and how much trail
    // is left behind it.
    property real progress: moving ? 0 : 1
    property real trail: 0.55
    property real fade: 1
    property real burst: 0
    readonly property var effects: Motion.fallback("default", "effects", Motion.scheme)

    // The squiggle, through these points (fractions of the hero), smoothed
    // with a Catmull-Rom spline into an even path.
    readonly property var stops: [[0.14, 0.72], [0.24, 0.30], [0.33, 0.20], [0.39, 0.42], [0.46, 0.78],
        [0.55, 0.70], [0.66, 0.50], [0.77, 0.40], [0.84, 0.38]]
    readonly property var path: {
        const out = [];
        const points = stops.map(point => [point[0] * width, point[1] * height]);
        if (width <= 0) return out;
        for (let index = 0; index < points.length - 1; index++) {
            const p0 = points[Math.max(0, index - 1)], p1 = points[index], p2 = points[index + 1], p3 = points[Math.min(points.length - 1, index + 2)];
            for (let step = 0; step < 24; step++) {
                const t = step / 24, t2 = t * t, t3 = t2 * t;
                out.push([0, 1].map(axis => 0.5 * ((2 * p1[axis]) + (-p0[axis] + p2[axis]) * t
                    + (2 * p0[axis] - 5 * p1[axis] + 4 * p2[axis] - p3[axis]) * t2 + (-p0[axis] + 3 * p1[axis] - 3 * p2[axis] + p3[axis]) * t3)));
            }
        }
        out.push(points[points.length - 1]);
        return out;
    }
    function at(fraction) {
        if (!path.length) return [0, 0];
        const position = Math.max(0, Math.min(1, fraction)) * (path.length - 1);
        const index = Math.floor(position), rest = position - index;
        const a = path[index], b = path[Math.min(path.length - 1, index + 1)];
        return [a[0] + (b[0] - a[0]) * rest, a[1] + (b[1] - a[1]) * rest];
    }
    onProgressChanged: stroke.requestPaint()
    onFadeChanged: stroke.requestPaint()
    onPathChanged: stroke.requestPaint()

    // The assistant's canvas: the dot grid.
    Assist.AssistDotGrid { anchors.fill: parent }

    // The trail: brightest at the pointer, thinning and fading behind it.
    Canvas {
        id: stroke
        anchors.fill: parent
        visible: false
        onPaint: {
            const context = getContext("2d");
            context.reset();
            const head = root.progress, tail = Math.max(0, head - root.trail);
            if (head <= 0 || root.fade <= 0) return;
            const segments = 60;
            context.lineCap = "round";
            context.lineJoin = "round";
            for (let index = 0; index < segments; index++) {
                const from = tail + (head - tail) * index / segments, to = tail + (head - tail) * (index + 1) / segments;
                const age = index / segments; // 0 at the tail, 1 at the pointer
                const a = root.at(from), b = root.at(to);
                context.strokeStyle = Qt.rgba(0.19, 0.53, 1, root.fade * Math.pow(age, 1.4));
                context.lineWidth = Units.dp(4) + Units.dp(8) * age;
                context.beginPath();
                context.moveTo(a[0], a[1]);
                context.lineTo(b[0], b[1]);
                context.stroke();
            }
        }
    }
    // A soft glow under the trail, and the trail itself on top.
    MultiEffect {
        anchors.fill: stroke
        source: stroke
        blurEnabled: true
        blurMax: 32
        blur: 1
        opacity: 0.9
        colorization: 1
        colorizationColor: AssistStyle.edgeFor("thinking")
    }
    MultiEffect {
        anchors.fill: stroke
        source: stroke
        blurEnabled: true
        blurMax: 8
        blur: 0.35
    }

    // The pointer, at the head of the trail.
    Item {
        id: pointer
        readonly property var head: root.at(root.progress)
        width: Units.dp(56)
        height: width
        // The arrow's tip (4, 4 in its 24 grid) sits on the path.
        x: head[0] - width * 4 / 24
        y: head[1] - height * 4 / 24
        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl("../../assets/cursor/magic-hero-arrow.svg")
            sourceSize: Qt.size(width * 2, height * 2)
            smooth: true
        }
        Image {
            id: sparkle
            width: parent.width * 0.36
            height: width
            x: parent.width * (19.3 / 24) - width / 2
            y: parent.height * (4.7 / 24) - height / 2
            source: Qt.resolvedUrl("../../assets/cursor/magic-hero-sparkle.svg")
            sourceSize: Qt.size(width * 2, height * 2)
            smooth: true
            scale: 0.85 + 0.4 * root.burst
            rotation: 90 * root.burst
            opacity: 0.85 + 0.15 * root.burst
        }
    }

    // What the real pointer offers once it wakes.
    MagicPointerPill {
        id: pill
        x: Math.max(Units.dp(8), Math.min(root.width - width - Units.dp(8), root.width * 0.46 - width / 2))
        y: root.height * 0.82 - height / 2
        shown: root.burst > 0.5 || !root.moving
    }

    SequentialAnimation {
        running: root.moving
        loops: Animation.Infinite
        ScriptAction { script: { root.progress = 0; root.fade = 1; root.burst = 0; } }
        PauseAnimation { duration: 350 }
        NumberAnimation { target: root; property: "progress"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutCubic }
        SpringAnimation { target: root; property: "burst"; from: 0; to: 1; spring: Motion.qtSpring(AssistStyle.release.stiffness); damping: AssistStyle.release.damping; epsilon: 0.002 }
        PauseAnimation { duration: 1300 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "fade"; to: 0; duration: root.effects.duration * 2; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "burst"; to: 0; duration: root.effects.duration * 2; easing.type: Easing.InOutCubic }
        }
        PauseAnimation { duration: 400 }
    }
}
