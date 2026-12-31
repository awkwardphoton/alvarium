pragma ComponentBehavior: Bound
import QtQuick
import "../.."

// The installer's illustrations: a few Material shapes per step, filled and
// outlined, in the palette's colors. "busy" is the cluster that turns while
// something is happening. Each piece: shape, x, y, size (fractions of the
// box), color (primary, container, tertiary, secondary, dark, outline),
// outline, rotation, spin (degrees of wobble), speed.
Item {
    id: root
    property string kind: "welcome"
    property bool animate: true
    readonly property real box: Math.min(width, height)
    readonly property var sets: ({
        welcome: [
            {shape: "12-sided-cookie", x: 0.58, y: 0.42, size: 0.78, outline: true, color: "outline", spin: 4, speed: 0.25},
            {shape: "sunny", x: 0.40, y: 0.58, size: 0.42, color: "container", spin: 10},
            {shape: "4-sided-cookie", x: 0.72, y: 0.30, size: 0.26, color: "primary", rotation: 20},
            {shape: "pill", x: 0.24, y: 0.30, size: 0.30, outline: true, color: "primary", rotation: -30},
            {shape: "circle", x: 0.78, y: 0.76, size: 0.16, color: "tertiary"}
        ],
        language: [
            {shape: "clamshell", x: 0.48, y: 0.56, size: 0.66, color: "container", rotation: -6, spin: 3},
            {shape: "circle", x: 0.66, y: 0.34, size: 0.40, outline: true, color: "outline", spin: 2},
            {shape: "square", x: 0.34, y: 0.50, size: 0.14, color: "primary", rotation: 8},
            {shape: "square", x: 0.52, y: 0.50, size: 0.14, color: "primary", rotation: -6},
            {shape: "pill", x: 0.44, y: 0.70, size: 0.30, color: "tertiary", rotation: 90}
        ],
        github: [
            {shape: "circle", x: 0.50, y: 0.50, size: 0.70, outline: true, color: "outline", spin: 2},
            {shape: "arrow", x: 0.50, y: 0.46, size: 0.36, color: "primary", rotation: 180},
            {shape: "pill", x: 0.50, y: 0.74, size: 0.40, color: "container", rotation: 90},
            {shape: "puffy", x: 0.80, y: 0.24, size: 0.18, color: "tertiary", spin: 6}
        ],
        bluetooth: [
            {shape: "pill", x: 0.40, y: 0.52, size: 0.62, outline: true, color: "outline", rotation: 90, spin: 2},
            {shape: "6-sided-cookie", x: 0.40, y: 0.36, size: 0.24, color: "primary"},
            {shape: "circle", x: 0.66, y: 0.40, size: 0.30, outline: true, color: "primary"},
            {shape: "circle", x: 0.72, y: 0.66, size: 0.18, color: "tertiary"}
        ],
        wifi: [
            {shape: "arch", x: 0.50, y: 0.50, size: 0.62, color: "container", spin: 3},
            {shape: "semicircle", x: 0.50, y: 0.40, size: 0.80, outline: true, color: "outline", spin: 2},
            {shape: "circle", x: 0.50, y: 0.66, size: 0.16, color: "primary"},
            {shape: "puffy", x: 0.80, y: 0.24, size: 0.18, color: "tertiary"}
        ],
        disk: [
            {shape: "square", x: 0.46, y: 0.52, size: 0.56, color: "container", rotation: -8, spin: 3},
            {shape: "circle", x: 0.46, y: 0.52, size: 0.30, outline: true, color: "primary"},
            {shape: "gem", x: 0.76, y: 0.30, size: 0.22, color: "primary"},
            {shape: "pill", x: 0.24, y: 0.82, size: 0.24, outline: true, color: "outline", rotation: 0}
        ],
        account: [
            {shape: "circle", x: 0.50, y: 0.50, size: 0.80, outline: true, color: "outline", spin: 0},
            {shape: "9-sided-cookie", x: 0.50, y: 0.38, size: 0.30, color: "primary"},
            {shape: "semicircle", x: 0.50, y: 0.72, size: 0.46, color: "container", spin: 2},
            {shape: "heart", x: 0.82, y: 0.22, size: 0.16, color: "tertiary"}
        ],
        tailscale: [
            {shape: "very-sunny", x: 0.52, y: 0.48, size: 0.76, outline: true, color: "outline", spin: 5, speed: 0.3},
            {shape: "4-leaf-clover", x: 0.52, y: 0.48, size: 0.40, color: "container"},
            {shape: "circle", x: 0.52, y: 0.48, size: 0.12, color: "primary"},
            {shape: "pentagon", x: 0.82, y: 0.80, size: 0.18, color: "tertiary"}
        ],
        options: [
            {shape: "pill", x: 0.46, y: 0.40, size: 0.56, outline: true, color: "outline", rotation: 90, spin: 2},
            {shape: "circle", x: 0.60, y: 0.40, size: 0.20, color: "primary"},
            {shape: "pill", x: 0.46, y: 0.70, size: 0.56, color: "container", rotation: 90, spin: 2},
            {shape: "diamond", x: 0.18, y: 0.20, size: 0.18, color: "tertiary"}
        ],
        review: [
            {shape: "puffy", x: 0.50, y: 0.50, size: 0.66, color: "container", spin: 5},
            {shape: "flower", x: 0.70, y: 0.30, size: 0.30, outline: true, color: "primary"},
            {shape: "triangle", x: 0.26, y: 0.76, size: 0.20, color: "primary", rotation: 15},
            {shape: "circle", x: 0.80, y: 0.78, size: 0.14, color: "tertiary"}
        ],
        // The turning cluster for waiting: like a loading indicator, but slower.
        busy: [
            {shape: "9-sided-cookie", x: 0.36, y: 0.58, size: 0.40, color: "dark", spin: 25, speed: 0.9},
            {shape: "soft-burst", x: 0.60, y: 0.40, size: 0.50, color: "primary", spin: 14, speed: 0.7},
            {shape: "circle", x: 0.46, y: 0.32, size: 0.22, color: "container", spin: 0, speed: 0.9},
            {shape: "pill", x: 0.56, y: 0.76, size: 0.26, color: "container", rotation: 60, spin: 20, speed: 0.8}
        ],
        finish: [
            {shape: "burst", x: 0.50, y: 0.48, size: 0.74, color: "container", spin: 6, speed: 0.4},
            {shape: "circle", x: 0.50, y: 0.48, size: 0.92, outline: true, color: "outline", spin: 0},
            {shape: "heart", x: 0.50, y: 0.48, size: 0.28, color: "primary", spin: 8},
            {shape: "sunny", x: 0.84, y: 0.20, size: 0.16, color: "tertiary"},
            {shape: "pill", x: 0.16, y: 0.80, size: 0.18, color: "primary", rotation: 45}
        ]
    })
    readonly property var pieces: sets[kind] || sets.welcome
    Accessible.ignored: true

    // The busy cluster turns slowly as a whole, besides each shape's own turn.
    property real orbit: 0
    FrameAnimation {
        running: root.kind === "busy" && root.animate && root.visible && !Motion.reducedMotion
        onTriggered: root.orbit = (root.orbit + Math.min(frameTime, 1 / 30) * 18) % 360
    }

    Item {
        anchors.centerIn: parent
        width: root.box
        height: root.box
        rotation: root.kind === "busy" ? root.orbit : 0
        Repeater {
            // A new kind makes new pieces, which spring in.
            model: root.kind ? root.pieces : []
            ShapeArtPiece {
                required property var modelData
                required property int index
                spec: modelData
                order: index
                box: root.box
                animate: root.animate
            }
        }
    }
}
