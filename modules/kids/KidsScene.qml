import QtQuick
import "../.."

// The Home page's picture: a hillside under a sky that follows the time of
// day, cut into a soft wavy shape that flows into the night background.
Item {
    id: root
    // 0 for daytime, 1 for evening; set from the clock.
    property real evening: 0
    readonly property color skyTop: Qt.tint("#8ED9F0", Qt.rgba(0.30, 0.25, 0.62, evening))
    readonly property color skyBottom: Qt.tint("#D3F3F7", Qt.rgba(0.98, 0.65, 0.48, evening * 0.9))
    readonly property real edge: width * 0.86

    onSkyTopChanged: scenery.requestPaint()

    Canvas {
        id: scenery
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        function outline(context) {
            const w = width, h = height;
            context.beginPath();
            context.moveTo(0, 0);
            context.lineTo(w * 0.84, 0);
            context.bezierCurveTo(w * 1.02, h * 0.16, w * 0.80, h * 0.34, w * 0.92, h * 0.52);
            context.bezierCurveTo(w * 1.03, h * 0.70, w * 0.86, h * 0.88, w * 0.96, h);
            context.lineTo(0, h);
            context.closePath();
        }
        function hill(context, color, points) {
            context.fillStyle = color;
            context.beginPath();
            context.moveTo(0, height);
            for (const point of points) context.lineTo(point[0] * width, point[1] * height);
            context.lineTo(width, height);
            context.closePath();
            context.fill();
        }
        function tree(context, x, y, size, color) {
            context.fillStyle = color;
            context.beginPath();
            context.moveTo(x, y - size * 2.2);
            context.lineTo(x + size * 0.7, y);
            context.lineTo(x - size * 0.7, y);
            context.closePath();
            context.fill();
        }
        onPaint: {
            const context = getContext("2d");
            context.reset();
            context.save();
            outline(context);
            context.clip();
            const sky = context.createLinearGradient(0, 0, 0, height);
            sky.addColorStop(0, root.skyTop);
            sky.addColorStop(1, root.skyBottom);
            context.fillStyle = sky;
            context.fillRect(0, 0, width, height);
            // Far mountains, middle hills and the near meadow.
            hill(context, Qt.tint("#6BBFDC", Qt.rgba(0.3, 0.25, 0.6, root.evening * 0.5)),
                [[0, 0.52], [0.14, 0.34], [0.26, 0.47], [0.42, 0.28], [0.58, 0.46], [0.74, 0.36], [0.92, 0.5], [1, 0.46]]);
            hill(context, Qt.tint("#3C9FC6", Qt.rgba(0.2, 0.2, 0.5, root.evening * 0.5)),
                [[0, 0.62], [0.2, 0.55], [0.4, 0.63], [0.62, 0.54], [0.86, 0.62], [1, 0.58]]);
            for (let index = 0; index < 9; index++)
                tree(context, width * (0.08 + index * 0.1 + (index % 2) * 0.03), height * (0.63 + (index % 3) * 0.015), Units.dp(14 + (index % 3) * 5), "#2C7FAE");
            context.fillStyle = Qt.tint("#2A7AA6", Qt.rgba(0.1, 0.1, 0.35, root.evening * 0.5));
            context.beginPath();
            context.moveTo(0, height * 0.74);
            context.bezierCurveTo(width * 0.3, height * 0.66, width * 0.6, height * 0.80, width, height * 0.72);
            context.lineTo(width, height);
            context.lineTo(0, height);
            context.closePath();
            context.fill();
            context.restore();
        }
    }

    // Sun by day, moon by evening, glowing softly.
    Item {
        id: sun
        x: root.width * 0.42
        y: root.height * 0.08
        width: Units.dp(110)
        height: width
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 1.5; height: width; radius: width / 2
            color: root.evening > 0.5 ? "#33FFFFFF" : "#40FFE9A8"
            SequentialAnimation on scale {
                running: !Motion.reducedMotion && root.visible
                loops: Animation.Infinite
                NumberAnimation { to: 1.12; duration: 2400; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 2400; easing.type: Easing.InOutSine }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: root.evening > 0.5 ? "#FFF6D8" : "#FFD86B"
        }
    }

    // Clouds drift across and wrap round, staying inside the picture.
    Repeater {
        model: [{y: 0.14, size: 1, speed: 70000, start: 0.05}, {y: 0.27, size: 0.7, speed: 90000, start: 0.55}, {y: 0.07, size: 0.55, speed: 110000, start: 0.75}]
        delegate: Item {
            id: cloud
            required property var modelData
            property real travel: modelData.start
            width: Units.dp(150) * modelData.size
            height: width * 0.45
            y: root.height * modelData.y
            x: -width + (travel % 1) * (root.edge * 0.82 + width)
            opacity: 0.95
            NumberAnimation on travel {
                running: !Motion.reducedMotion && root.visible
                from: cloud.modelData.start; to: cloud.modelData.start + 1
                duration: cloud.modelData.speed; loops: Animation.Infinite
            }
            Rectangle { x: 0; y: parent.height * 0.42; width: parent.width; height: parent.height * 0.58; radius: height / 2; color: "white" }
            Rectangle { x: parent.width * 0.18; y: parent.height * 0.12; width: parent.width * 0.38; height: width; radius: width / 2; color: "white" }
            Rectangle { x: parent.width * 0.44; y: 0; width: parent.width * 0.42; height: width; radius: width / 2; color: "white" }
        }
    }
}
