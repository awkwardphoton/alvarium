import QtQuick
import Quickshell
import "../.."
import "../../components" as UI

// Paint: finger or mouse painting on a big sheet of paper. Ten colours, three
// brush sizes, a rubber, undo and a fresh page. Pictures save themselves to
// ~/Pictures/Kids Drawings when the child goes back. On a controller,
// left and right pick a colour, up and down the brush size.
Item {
    id: root
    required property var space
    property bool shown: false
    readonly property var colors: ["#F0524A", "#FF9F3C", "#FFD84D", "#3FD58E", "#2FB8C6", "#3C7BFF", "#9B6BF0", "#FF8FB8", "#8B5A3C", "#1E1B33"]
    readonly property var sizes: [8, 18, 36]
    property int colorIndex: 0
    property int sizeIndex: 1
    property bool erasing: false
    // Each stroke: {color, width, points: [x, y, x, y, ...]}.
    property var strokes: []
    property bool dirty: false
    readonly property string folder: space.homeDir + "/Pictures/Kids Drawings"
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }

    function close() {
        if (dirty) saveDrawing();
        space.closeOverlay();
    }
    function saveDrawing() {
        const stamp = new Date().toISOString().replace(/[:T]/g, "-").replace(/\..*$/, "");
        Quickshell.execDetached(["mkdir", "-p", folder]);
        saveLater.path = folder + "/drawing-" + stamp + ".png";
        saveLater.restart();
    }
    // mkdir runs on its own; give it a moment before writing.
    Timer {
        id: saveLater
        property string path: ""
        interval: 250
        onTriggered: paper.grabToImage(result => result.saveToFile(path))
    }
    function fresh() {
        if (dirty) saveDrawing();
        strokes = [];
        dirty = false;
        canvas.redraw();
        space.sound("switch-off");
    }
    function undo() {
        if (!strokes.length) return;
        strokes = strokes.slice(0, -1);
        canvas.redraw();
    }
    function pick(index) {
        colorIndex = index;
        erasing = false;
        space.sound("button-pressed");
    }
    function input(action) {
        if (action === "back") close();
        else if (action === "left") pick((colorIndex + colors.length - 1) % colors.length);
        else if (action === "right") pick((colorIndex + 1) % colors.length);
        else if (action === "up") sizeIndex = Math.min(sizes.length - 1, sizeIndex + 1);
        else if (action === "down") sizeIndex = Math.max(0, sizeIndex - 1);
        else if (action === "activate") erasing = !erasing;
    }

    Rectangle {
        anchors.fill: parent
        color: "#FFE9C7"
        // Stops clicks reaching the page underneath.
        MouseArea { anchors.fill: parent }
    }

    Rectangle {
        id: paper
        x: Units.dp(116)
        y: Units.dp(24)
        width: parent.width - x - Units.dp(132)
        height: parent.height - y - Units.dp(132)
        radius: Units.dp(28)
        color: "white"
        scale: root.shown ? 1 : 0.94
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.001 }
        }
        Canvas {
            id: canvas
            objectName: "kidsPaintCanvas"
            anchors.fill: parent
            anchors.margins: Units.dp(4)
            property bool full: true
            // Where incremental drawing got to in the last stroke.
            property int drawnPoints: 0
            function redraw() { full = true; requestPaint(); }
            onWidthChanged: redraw()
            onHeightChanged: redraw()
            function strokeSegment(context, stroke, from) {
                const points = stroke.points;
                context.strokeStyle = stroke.color;
                context.fillStyle = stroke.color;
                context.lineWidth = stroke.width;
                context.lineCap = "round";
                context.lineJoin = "round";
                if (points.length === 2) {
                    context.beginPath();
                    context.arc(points[0], points[1], stroke.width / 2, 0, Math.PI * 2);
                    context.fill();
                    return;
                }
                context.beginPath();
                const start = Math.max(0, from - 2);
                context.moveTo(points[start], points[start + 1]);
                for (let index = start + 2; index < points.length; index += 2) context.lineTo(points[index], points[index + 1]);
                context.stroke();
            }
            onPaint: {
                const context = getContext("2d");
                const strokes = root.strokes;
                if (full) {
                    context.reset();
                    for (const stroke of strokes) strokeSegment(context, stroke, 0);
                    full = false;
                } else if (strokes.length) {
                    strokeSegment(context, strokes[strokes.length - 1], drawnPoints);
                }
                drawnPoints = strokes.length ? strokes[strokes.length - 1].points.length : 0;
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                cursorShape: Qt.CrossCursor
                onPressed: mouse => {
                    const stroke = {color: root.erasing ? "#FFFFFF" : root.colors[root.colorIndex],
                        width: Units.dp(root.sizes[root.sizeIndex]) * (root.erasing ? 1.6 : 1), points: [mouse.x, mouse.y]};
                    root.strokes.push(stroke);
                    root.dirty = true;
                    canvas.drawnPoints = 0;
                    canvas.requestPaint();
                }
                onPositionChanged: mouse => {
                    const stroke = root.strokes[root.strokes.length - 1];
                    if (!stroke) return;
                    stroke.points.push(mouse.x, mouse.y);
                    canvas.requestPaint();
                }
            }
        }
    }

    // Way back, top left.
    KidsRoundButton {
        objectName: "kidsPaintBack"
        x: Units.dp(28); y: Units.dp(28)
        symbol: "arrow_back"
        accessibleName: "Back"
        background: KidsStyle.pages[4].color
        foreground: "white"
        onClicked: root.close()
    }

    // Brush sizes, rubber, undo and a fresh page down the right.
    Column {
        anchors.right: parent.right
        anchors.rightMargin: Units.dp(28)
        anchors.verticalCenter: paper.verticalCenter
        spacing: Units.dp(14)
        Repeater {
            model: root.sizes
            delegate: Item {
                id: sizeButton
                required property int modelData
                required property int index
                readonly property bool selected: root.sizeIndex === index
                width: Units.dp(76); height: width
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: sizeButton.selected ? "white" : "#80FFFFFF"
                    border.width: sizeButton.selected ? Units.dp(4) : 0
                    border.color: root.erasing ? KidsStyle.inkSoft : root.colors[root.colorIndex]
                    scale: sizeTap.pressed ? 0.88 : sizeButton.selected ? 1.08 : 1
                    Behavior on scale {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: Units.dp(sizeButton.modelData); height: width; radius: width / 2
                        color: root.erasing ? "#C9C6D6" : root.colors[root.colorIndex]
                    }
                }
                MouseArea { id: sizeTap; anchors.fill: parent; onClicked: { root.sizeIndex = sizeButton.index; root.space.sound("button-pressed"); } }
            }
        }
        KidsRoundButton {
            size: Units.dp(76)
            symbol: "ink_eraser"
            accessibleName: "Rubber"
            background: root.erasing ? KidsStyle.ink : "white"
            foreground: root.erasing ? "white" : KidsStyle.ink
            onClicked: { root.erasing = !root.erasing; root.space.sound("button-pressed"); }
        }
        KidsRoundButton {
            size: Units.dp(76)
            symbol: "undo"
            accessibleName: "Undo"
            onClicked: root.undo()
        }
        KidsRoundButton {
            objectName: "kidsPaintFresh"
            size: Units.dp(76)
            symbol: "note_add"
            accessibleName: "New picture"
            onClicked: root.fresh()
        }
    }

    // Colours along the bottom.
    Rectangle {
        anchors.horizontalCenter: paper.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Units.dp(22)
        width: swatches.implicitWidth + Units.dp(28)
        height: Units.dp(92)
        radius: height / 2
        color: "white"
        Row {
            id: swatches
            anchors.centerIn: parent
            spacing: Units.dp(10)
            Repeater {
                model: root.colors
                delegate: Rectangle {
                    id: swatch
                    objectName: "kidsSwatch-" + index
                    required property string modelData
                    required property int index
                    readonly property bool selected: !root.erasing && root.colorIndex === index
                    width: Units.dp(60); height: width; radius: width / 2
                    color: modelData
                    y: selected ? -Units.dp(8) : 0
                    scale: swatchTap.pressed ? 0.85 : 1
                    Behavior on y {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.6; epsilon: 0.25 }
                    }
                    Behavior on scale {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
                    }
                    UI.MaterialIcon {
                        anchors.centerIn: parent
                        visible: swatch.selected
                        icon: "check"; iconSize: Units.dp(32); fill: 1; weight: 700
                        color: swatch.index === 2 ? KidsStyle.ink : "white"
                    }
                    MouseArea { id: swatchTap; anchors.fill: parent; onClicked: root.pick(swatch.index) }
                }
            }
        }
    }
}
