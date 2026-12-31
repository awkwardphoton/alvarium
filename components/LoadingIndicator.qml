import QtQuick
import ".."
import "../assets/shapes"

Item {
    id: root
    property bool running: true
    property bool shapeContainer: false
    property real size: Units.dp(28)
    readonly property real containerSize: diameter * 38 / 28
    property color color: shapeContainer ? Theme.onPrimaryContainer : Theme.primary
    property real diameter: size
    property real peakScale: 1.1
    readonly property var shapes: ["9-sided-cookie", "pentagon", "pill", "sunny",
        "4-sided-cookie", "oval", "soft-burst"]
    readonly property string shapeName: shapes[shapeIndex]
    property int shapeIndex: shapes.length - 1
    property real cycleElapsed: 0
    property real globalAngle: 0
    property real turnAngle: 0
    readonly property real cycleDuration: Motion.durationLong4 + Motion.durationShort1
    readonly property real globalRotationDuration: Motion.durationExtraLong4 * 14 / 3
    readonly property real rawMorph: springProgress(cycleElapsed / 1000)
    readonly property real morph: Math.max(0, Math.min(1, rawMorph))
    readonly property real springOvershoot: Math.exp(-Motion.springLoadingSpatialDamping * Math.PI
        / Math.sqrt(1 - Math.pow(Motion.springLoadingSpatialDamping, 2)))
    readonly property real pulse: 1 + (peakScale - 1)
        * Math.min(1, Math.max(0, (rawMorph - 1) / springOvershoot))
    readonly property real angle: (globalAngle + turnAngle + rawMorph * 90) % 360
    property var fromOutline: []
    property var toOutline: []
    property bool ready: false
    implicitWidth: diameter * 48 / 28
    implicitHeight: implicitWidth
    Accessible.role: Accessible.ProgressBar
    Accessible.name: "Loading"
    Accessible.description: "In progress"

    function outline(name) {
        const points = ShapeGeometry.outlines[name];
        // Fit every outline inside the same circle, preserving room while rotating.
        const extent = Math.max(...points.map(p => Math.hypot(p[0], p[1])));
        return points.map(p => [p[0] / extent, p[1] / extent]);
    }
    function alignedOutline(source, target) {
        // Match nearby boundary points without changing the target silhouette.
        // A topmost-point start can otherwise twist between unlike shapes.
        let bestOffset = 0;
        let bestDistance = Infinity;
        for (let offset = 0; offset < target.length; ++offset) {
            let distance = 0;
            for (let i = 0; i < source.length; ++i) {
                const point = target[(i + offset) % target.length];
                const dx = source[i][0] - point[0];
                const dy = source[i][1] - point[1];
                distance += dx * dx + dy * dy;
                if (distance >= bestDistance) break;
            }
            if (distance < bestDistance) { bestDistance = distance; bestOffset = offset; }
        }
        return target.map((_, i) => target[(i + bestOffset) % target.length]);
    }
    function springProgress(seconds) {
        const damping = Motion.springLoadingSpatialDamping;
        const frequency = Math.sqrt(Motion.springLoadingSpatialStiffness);
        const damped = frequency * Math.sqrt(1 - damping * damping);
        function response(t) {
            return 1 - Math.exp(-damping * frequency * t)
                * (Math.cos(damped * t) + damping * frequency / damped * Math.sin(damped * t));
        }
        // The spring reaches the next cycle at exactly 1, avoiding a boundary snap.
        return response(seconds) / response(cycleDuration / 1000);
    }
    function nextShape() {
        fromOutline = toOutline;
        shapeIndex = (shapeIndex + 1) % shapes.length;
        toOutline = alignedOutline(fromOutline, outline(shapes[(shapeIndex + 1) % shapes.length]));
        turnAngle = (turnAngle + 90) % 360;
    }
    Component.onCompleted: {
        fromOutline = outline(shapeName);
        toOutline = alignedOutline(fromOutline, outline(shapes[(shapeIndex + 1) % shapes.length]));
        ready = true;
        canvas.requestPaint();
    }
    onMorphChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    FrameAnimation {
        running: root.ready && root.running && root.visible && !Motion.reducedMotion
        onTriggered: {
            const milliseconds = Math.min(frameTime, 1 / 30) * 1000;
            // Advance geometry and quarter-turn from the same spring clock.
            let elapsed = root.cycleElapsed + milliseconds;
            while (elapsed >= root.cycleDuration) {
                elapsed -= root.cycleDuration;
                root.nextShape();
            }
            root.cycleElapsed = elapsed;
            root.globalAngle = (root.globalAngle + milliseconds * 360 / root.globalRotationDuration) % 360;
        }
    }
    Rectangle {
        objectName: "shapeContainer"
        visible: root.shapeContainer
        anchors.centerIn: parent
        width: root.containerSize
        height: width
        radius: height / 2
        color: Theme.primaryContainer
    }
    Item {
        objectName: "animatedShape"
        anchors.centerIn: parent
        width: root.diameter
        height: width
        rotation: root.angle
        scale: root.pulse
        Canvas {
            id: canvas
            anchors.centerIn: parent
            width: parent.width * 4
            height: parent.height * 4
            scale: 0.25
            antialiasing: true
            smooth: true
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (!root.ready) return;
                const radius = Math.min(width, height) / 2 - 1;
                ctx.fillStyle = root.color;
                ctx.beginPath();
                for (let i = 0; i < root.toOutline.length; ++i) {
                    const a = root.fromOutline[i];
                    const b = root.toOutline[i];
                    const x = width / 2 + (a[0] + (b[0] - a[0]) * root.morph) * radius;
                    const y = height / 2 + (a[1] + (b[1] - a[1]) * root.morph) * radius;
                    if (i === 0) ctx.moveTo(x, y);
                    else ctx.lineTo(x, y);
                }
                ctx.closePath();
                ctx.fill();
            }
        }
    }
}
