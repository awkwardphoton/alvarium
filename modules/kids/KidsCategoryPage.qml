import QtQuick
import "../.."
import "../../components" as UI

// Play, Read, Watch or Create: a coloured header with the page's picture and
// name, filter chips when the page has groups, and a grid of big tiles.
Item {
    id: root
    required property var space
    property int pageIndex: 1
    readonly property var info: KidsStyle.pages[pageIndex]
    readonly property bool active: space.page === pageIndex
    readonly property bool showFocus: space.keyboardMode && space.zone === "content" && space.overlay === "" && active

    function input(action) { return itemGrid.input(action); }

    // Header.
    Rectangle {
        id: header
        width: parent.width
        height: Math.max(Units.dp(220), parent.height * 0.3)
        color: root.info.color
        clip: true
        Canvas {
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const context = getContext("2d");
                context.reset();
                context.strokeStyle = "rgba(255,255,255,0.13)";
                context.lineWidth = Units.dp(4);
                const step = Units.dp(120);
                for (let line = 0; line * step < width + step; line++) {
                    context.beginPath();
                    for (let y = -10; y <= height + 10; y += 10) {
                        const x = line * step + Math.sin(y / height * Math.PI * 1.6 + line) * step * 0.35;
                        if (y === -10) context.moveTo(x, y); else context.lineTo(x, y);
                    }
                    context.stroke();
                }
            }
        }
        // Floating bubbles drifting up and down.
        Repeater {
            model: 7
            delegate: Rectangle {
                required property int index
                readonly property real seed: Math.abs(Math.sin((index + root.pageIndex * 7) * 91.7) * 9341.1) % 1
                width: Units.dp(14 + seed * 34); height: width; radius: width / 2
                color: "#26FFFFFF"
                x: header.width * (0.45 + 0.52 * ((index + seed) / 7.5))
                y: header.height * (0.15 + seed * 0.55)
                SequentialAnimation on y {
                    running: !Motion.reducedMotion && root.active
                    loops: Animation.Infinite
                    NumberAnimation { to: header.height * (0.1 + seed * 0.55); duration: 2600 + seed * 2000; easing.type: Easing.InOutSine }
                    NumberAnimation { to: header.height * (0.2 + seed * 0.55); duration: 2600 + seed * 2000; easing.type: Easing.InOutSine }
                }
            }
        }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: KidsStyle.gutter + Units.dp(16)
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -Units.dp(16)
            spacing: Units.dp(28)
            Rectangle {
                id: emblem
                width: Units.dp(132); height: width; radius: width / 2
                color: root.info.soft
                scale: root.active ? 1 : 0.5
                rotation: root.active ? 0 : -25
                Behavior on scale {
                    enabled: !Motion.reducedMotion
                    SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.55; epsilon: 0.001 }
                }
                Behavior on rotation {
                    enabled: !Motion.reducedMotion
                    SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.55; epsilon: 0.1 }
                }
                UI.MaterialIcon { anchors.centerIn: parent; icon: root.info.symbol; iconSize: Units.dp(78); fill: 1; color: root.info.color }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.info.label
                font.family: KidsStyle.family
                font.pixelSize: Units.dp(72)
                font.weight: Font.Bold
                color: "white"
            }
        }
    }

    // Body.
    Rectangle {
        id: body
        y: header.height - Units.dp(44)
        width: parent.width
        height: parent.height - y
        color: KidsStyle.paper
        topLeftRadius: Units.dp(44)
        topRightRadius: Units.dp(44)

        KidsItemGrid {
            id: itemGrid
            anchors.fill: parent
            space: root.space
            info: root.info
            active: root.active
            showFocus: root.showFocus
            allItems: root.space.itemsByPage[root.info.key] ?? []
            emptyHint: root.info.key === "watch" ? "Grown-ups: put videos in " + root.space.config.videoFolder
                : root.info.key === "read" ? "Grown-ups: put books in " + root.space.config.bookFolder
                : "Grown-ups: add some with the lock button."
        }
    }
}
