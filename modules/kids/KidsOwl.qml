import QtQuick
import QtQuick.Shapes
import "../.."

// Kids Space's mascot: a round purple owl that blinks, glances around, and
// waves when greeted or tapped. Drawn on a 200 × 260 grid and scaled to fit.
Item {
    id: root
    property color body: "#7B5BD6"
    property color wing: "#5D40B5"
    property color belly: "#F6DDB0"
    property color beak: "#FF9A3C"
    // Where the eyes look, from -1 to 1 on each axis.
    property real lookX: 0
    property real lookY: 0
    readonly property real unit: Math.min(width / 200, height / 260)
    implicitWidth: Units.dp(200)
    implicitHeight: Units.dp(260)

    function wave() { if (!Motion.reducedMotion) waving.restart(); }
    function blink() { if (!Motion.reducedMotion) blinking.restart(); }

    Item {
        id: art
        width: 200
        height: 260
        anchors.centerIn: parent
        scale: root.unit
        transformOrigin: Item.Center

        // Gentle breathing.
        transform: Scale {
            id: breath
            origin.x: 100; origin.y: 250
            yScale: 1
            SequentialAnimation on yScale {
                running: !Motion.reducedMotion && root.visible
                loops: Animation.Infinite
                NumberAnimation { to: 1.025; duration: 1700; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 1700; easing.type: Easing.InOutSine }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // Feet
            ShapePath {
                fillColor: root.beak; strokeColor: "transparent"
                PathSvg { path: "M64 246 C64 236 92 236 92 246 C92 254 64 254 64 246 Z M108 246 C108 236 136 236 136 246 C136 254 108 254 108 246 Z" }
            }
            // Ear tufts and body
            ShapePath {
                fillColor: root.body; strokeColor: "transparent"
                PathSvg { path: "M40 96 L30 30 L84 62 Z M160 96 L170 30 L116 62 Z M100 52 C152 52 180 98 180 150 C180 212 146 248 100 248 C54 248 20 212 20 150 C20 98 48 52 100 52 Z" }
            }
            // Belly with three feather marks
            ShapePath {
                fillColor: root.belly; strokeColor: "transparent"
                PathSvg { path: "M100 138 C136 138 152 174 152 202 C152 230 130 244 100 244 C70 244 48 230 48 202 C48 174 64 138 100 138 Z" }
            }
            ShapePath {
                fillColor: "transparent"; strokeColor: "#E3BE85"; strokeWidth: 4; capStyle: ShapePath.RoundCap
                PathSvg { path: "M80 186 Q88 194 96 186 M104 186 Q112 194 120 186 M92 210 Q100 218 108 210" }
            }
            // Beak
            ShapePath {
                fillColor: root.beak; strokeColor: "transparent"
                PathSvg { path: "M88 132 Q100 128 112 132 Q106 152 100 156 Q94 152 88 132 Z" }
            }
            // Rosy cheeks
            ShapePath {
                fillColor: "#66FF8FB8"; strokeColor: "transparent"
                PathSvg { path: "M34 140 a12 8 0 1 0 24 0 a12 8 0 1 0 -24 0 Z M142 140 a12 8 0 1 0 24 0 a12 8 0 1 0 -24 0 Z" }
            }
        }

        // Left wing stays tucked; the right one waves from the shoulder.
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.wing; strokeColor: "transparent"
                PathSvg { path: "M30 132 C4 154 6 204 30 228 C44 202 50 168 30 132 Z" }
            }
        }
        Shape {
            id: rightWing
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            transform: Rotation { id: wingTurn; origin.x: 166; origin.y: 140; angle: 0 }
            ShapePath {
                fillColor: root.wing; strokeColor: "transparent"
                PathSvg { path: "M170 132 C196 154 194 204 170 228 C156 202 150 168 170 132 Z" }
            }
        }

        Repeater {
            model: [70, 130]
            delegate: Item {
                id: eye
                required property real modelData
                x: modelData - 31; y: 82
                width: 62; height: 62
                transform: Scale { origin.y: 31; yScale: eyelid.open }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "white"
                    border.color: "#3D2A80"; border.width: 3
                }
                Rectangle {
                    width: 28; height: 28; radius: 14
                    color: KidsStyle.ink
                    x: 17 + root.lookX * 10
                    y: 17 + root.lookY * 10
                    Behavior on x { enabled: !Motion.reducedMotion; SpringAnimation { spring: 3; damping: 0.35; epsilon: 0.1 } }
                    Behavior on y { enabled: !Motion.reducedMotion; SpringAnimation { spring: 3; damping: 0.35; epsilon: 0.1 } }
                    Rectangle { x: 6; y: 5; width: 9; height: 9; radius: 4.5; color: "white" }
                }
            }
        }
    }

    QtObject { id: eyelid; property real open: 1 }
    SequentialAnimation {
        id: blinking
        NumberAnimation { target: eyelid; property: "open"; to: 0.08; duration: 70; easing.type: Easing.InQuad }
        NumberAnimation { target: eyelid; property: "open"; to: 1; duration: 110; easing.type: Easing.OutQuad }
    }
    SequentialAnimation {
        id: waving
        loops: 1
        NumberAnimation { target: wingTurn; property: "angle"; to: -58; duration: 220; easing.type: Easing.OutBack }
        SequentialAnimation {
            loops: 3
            NumberAnimation { target: wingTurn; property: "angle"; to: -30; duration: 170; easing.type: Easing.InOutSine }
            NumberAnimation { target: wingTurn; property: "angle"; to: -58; duration: 170; easing.type: Easing.InOutSine }
        }
        NumberAnimation { target: wingTurn; property: "angle"; to: 0; duration: 360; easing.type: Easing.OutBack }
    }
    // Blinks and glances every few seconds, never in lockstep.
    Timer {
        running: root.visible && !Motion.reducedMotion
        repeat: true
        interval: 2600
        onTriggered: {
            interval = 2200 + Math.random() * 3200;
            if (Math.random() < 0.6) root.blink();
            else { root.lookX = Math.random() * 1.6 - 0.8; root.lookY = Math.random() * 0.8 - 0.3; }
        }
    }
}
