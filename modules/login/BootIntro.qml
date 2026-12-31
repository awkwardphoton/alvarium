import QtQuick
import QtQuick.Window
import "styles"
import "tokens" as Shapes
import "styles/Palette.js" as Palette

// Stage 2 of the Alvarium boot. The Plymouth splash (plymouth/alvarium.script) ends on a
// primary dot in the middle of a dark-background screen. Plymouth then quits and the
// display server starts (a second or two of black), so this grows the same dot back in
// on its first frames. The dot splits into two seeds, which burst into Material shapes;
// the shapes then fly off the edges while the background fades into the wallpaper.
// Sizes are fractions of the height, shared with scripts/export-plymouth-theme.
Item {
    id: root
    objectName: "bootIntro"
    property real t: 0
    // 0 to 1: drives LoginScene's clock entrance once the shapes clear.
    readonly property real entrance: Math.max(0, Math.min(1, spring(t - entranceStart, slowSpatial)))
    readonly property bool finished: t >= total
    readonly property var dark: Palette.schemes.dark || Palette.schemes.light
    // The dot and background match the installed splash (export-plymouth-theme writes
    // them), even when the wallpaper has changed since; the shapes use the live palette.
    readonly property var splash: {
        const fallback = {background: dark.background, primary: dark.primary};
        // themes/strix is the splash of a computer set up before the rename.
        for (const theme of ["alvarium", "strix"]) {
            try {
                const request = new XMLHttpRequest();
                request.open("GET", "file:///usr/share/plymouth/themes/" + theme + "/colors.json", false);
                request.send();
                const data = JSON.parse(request.responseText);
                if (/^#[0-9a-fA-F]{6}$/.test(data.background) && /^#[0-9a-fA-F]{6}$/.test(data.primary)) return data;
            } catch (_) {}
        }
        return fallback;
    }
    readonly property real dotSize: height * 0.03
    readonly property real splitStart: 0.3
    readonly property real burstStart: 0.65
    readonly property real exitStart: 1.8
    readonly property real entranceStart: 2.1
    readonly property real total: 3.0
    // Frames drawn since start(); the clock waits for the window to really be on screen.
    property int framesShown: -1
    // [damping ratio, stiffness] from the Motion tokens; the burst is looser than any token spring.
    readonly property var defaultSpatial: [Motion.springDefaultSpatialDamping, Motion.springDefaultSpatialStiffness]
    readonly property var fastSpatial: [Motion.springFastSpatialDamping, Motion.springFastSpatialStiffness]
    readonly property var slowSpatial: [Motion.springSlowSpatialDamping, Motion.springSlowSpatialStiffness]
    readonly property var burstSpring: [0.62, 120]
    readonly property var shapeNames: ["9-sided-cookie", "pentagon", "pill", "sunny", "4-sided-cookie", "gem",
        "4-leaf-clover", "semicircle", "triangle", "arch", "heart", "flower", "soft-burst"]
    readonly property var roles: [dark.primary, dark.primary, dark.secondary, dark.tertiary, dark.tertiary,
        dark.primary_container, dark.secondary_container, dark.tertiary_container, dark.on_surface_variant]
    // Two seeds: a large and a small dot, offset from the centre.
    readonly property var seeds: [Qt.point(-0.027, -0.01), Qt.point(0.05, 0.037)]
    readonly property var seedSizes: [0.037, 0.02]
    readonly property var particles: generate(58)

    // The greeter's first frames are slow (fonts, wallpaper, shaders): start timing only
    // once a few have reached the screen, or the dot and split play while nothing shows.
    function start() { framesShown = 0; }
    Connections {
        target: root.Window.window
        enabled: root.framesShown >= 0
        function onFrameSwapped() {
            if (++root.framesShown < 3) return;
            root.framesShown = -1;
            clock.restart();
        }
    }
    // Hold on one moment, for render tests.
    function seek(seconds) { framesShown = -1; clock.stop(); t = seconds; }
    // A key or click during the burst sends the shapes away immediately.
    function skip() {
        if (t >= exitStart) return;
        clock.stop(); clock.from = exitStart; clock.duration = Math.round((total - exitStart) * 1000); clock.start();
    }
    function spring(seconds, params) {
        if (seconds <= 0) return 0;
        const damping = params[0], w = Math.sqrt(params[1]);
        if (damping >= 1) return 1 - Math.exp(-w * seconds) * (1 + w * seconds);
        const wd = w * Math.sqrt(1 - damping * damping);
        return 1 - Math.exp(-damping * w * seconds) * (Math.cos(wd * seconds) + damping * w / wd * Math.sin(wd * seconds));
    }
    function accelerate(x) { const c = Math.max(0, Math.min(1, x)); return c * c * c; }
    function decelerate(x) { const c = Math.max(0, Math.min(1, x)); return 1 - Math.pow(1 - c, 3); }
    function generate(count) {
        let seed = 7;
        const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
        const list = [];
        for (let i = 0; i < count; ++i) {
            const which = rand() < 0.7 ? 0 : 1;
            const angle = rand() * Math.PI * 2, reach = 0.12 + 0.88 * Math.sqrt(rand());
            list.push({seed: which, angle: angle, reach: reach, size: 0.027 + rand() * 0.057,
                shape: shapeNames[Math.floor(rand() * shapeNames.length)], color: roles[Math.floor(rand() * roles.length)],
                rotation: rand() * 360, spin: (rand() - 0.5) * 400, delay: rand() * 0.14, phase: rand() * 6.28, stagger: rand() * 0.25});
        }
        return list;
    }

    NumberAnimation on t {
        id: clock
        running: false
        from: 0; to: root.total
        duration: Math.round(root.total * 1000)
    }

    Rectangle {
        anchors.fill: parent
        color: root.splash.background
        opacity: 1 - root.decelerate((root.t - root.exitStart - 0.05) / 0.65)
    }

    Repeater {
        model: root.seeds.length
        Rectangle {
            required property int index
            readonly property real appear: Math.max(0, Math.min(1.1, root.spring(root.t, root.fastSpatial)))
            readonly property real split: root.spring(root.t - root.splitStart, root.defaultSpatial)
            readonly property real drain: 1 - Math.max(0, Math.min(1, (root.t - root.burstStart) / 0.3))
            width: (root.dotSize * appear + (root.height * root.seedSizes[index] - root.dotSize) * Math.min(1.1, split)) * drain
            height: width; radius: width / 2
            x: root.width / 2 + root.height * root.seeds[index].x * split - width / 2
            y: root.height / 2 + root.height * root.seeds[index].y * split - height / 2
            color: root.splash.primary
            visible: width > 0
        }
    }

    Repeater {
        model: root.particles
        Item {
            id: particle
            required property var modelData
            readonly property var p: modelData
            readonly property real burst: root.t - root.burstStart - p.delay
            readonly property real reach: root.spring(burst, root.burstSpring)
            readonly property real leave: root.accelerate((root.t - root.exitStart - p.stagger) / 0.7)
            readonly property real originX: root.width / 2 + root.height * root.seeds[p.seed].x
            readonly property real originY: root.height / 2 + root.height * root.seeds[p.seed].y
            readonly property real drift: Math.sin(root.t * 1.3 + p.phase) * root.height * 0.012 * Math.max(0, Math.min(1, burst))
            readonly property real burstX: Math.max(0.03 * root.width, Math.min(0.97 * root.width, originX + Math.cos(p.angle) * 0.49 * root.width * p.reach))
            readonly property real burstY: Math.max(0.05 * root.height, Math.min(0.95 * root.height, originY + Math.sin(p.angle) * 0.45 * root.height * p.reach))
            // Leave along the line from the centre, far enough to clear any edge.
            readonly property real away: Math.atan2(burstY - root.height / 2, burstX - root.width / 2)
            readonly property real cx: originX + (burstX - originX) * reach + drift + Math.cos(away) * Math.max(root.width, root.height) * 0.7 * leave
            readonly property real cy: originY + (burstY - originY) * reach - drift * 0.6 + Math.sin(away) * Math.max(root.width, root.height) * 0.7 * leave
            visible: burst > 0 && leave < 1
            width: root.height * p.size; height: width
            x: cx - width / 2; y: cy - height / 2
            scale: Math.min(1.15, Math.max(0, root.spring(burst, root.fastSpatial))) * (1 + 0.3 * leave)
            rotation: p.rotation + p.spin * (1 - Math.exp(-Math.max(0, burst) * 1.6))
            opacity: 1 - leave
            Canvas {
                anchors.fill: parent
                antialiasing: true
                onWidthChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const points = Shapes.ShapeGeometry.outlines[particle.p.shape] || Shapes.ShapeGeometry.outlines.circle;
                    const r = Math.min(width, height) / 2;
                    ctx.beginPath();
                    for (let i = 0; i < points.length; i += 2) {
                        const x = width / 2 + points[i][0] * r, y = height / 2 + points[i][1] * r;
                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                    }
                    ctx.closePath(); ctx.fillStyle = particle.p.color; ctx.fill();
                }
            }
        }
    }
}
