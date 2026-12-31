pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "tokens"

TextField {
    id: root
    property QtObject motion: Motion
    property color dotColor: "#F5EFF7"
    property color textColor: "#F5EFF7"
    property color highlightColor: "#695580"
    property color highlightTextColor: "#F5EFF7"
    property real unitScale: 1
    function dp(value) { return Math.round(value * unitScale); }
    property var passwordShapes: ["oval", "triangle", "diamond", "pentagon", "sunny", "4-leaf-clover", "flower"]
    readonly property bool masked: echoMode === TextInput.Password
    readonly property int dotCount: dots.count
    property bool syncQueued: false
    property int animationRevision: 0
    color: masked ? "transparent" : textColor
    selectionColor: masked ? "transparent" : highlightColor
    selectedTextColor: masked ? "transparent" : highlightTextColor
    cursorVisible: false
    cursorDelegate: Item { width: 0; height: 0; visible: false }
    function randomShape() {
        const names = root.passwordShapes.filter(name => ShapeGeometry.outlines[name]);
        return names.length ? names[Math.floor(Math.random() * names.length)] : "triangle";
    }
    function syncDots() {
        if (syncQueued) return;
        syncQueued = true;
        Qt.callLater(() => {
            syncQueued = false;
            const count = root.text.length;
            const difference = count - dots.count;
            if (difference > 0) {
                const position = Math.max(0, Math.min(dots.count, root.cursorPosition - difference));
                for (let i = 0; i < difference; ++i)
                    dots.insert(position + i, {shapeName: randomShape(), revision: ++animationRevision});
            } else if (difference < 0) {
                dots.remove(Math.max(0, Math.min(count, root.cursorPosition)), -difference);
            } else if (count > 0) {
                const position = Math.max(0, Math.min(count - 1, root.cursorPosition - 1));
                dots.set(position, {shapeName: randomShape(), revision: ++animationRevision});
            }
        });
    }
    onTextChanged: syncDots()
    ListModel { id: dots }
    Item {
        id: pipViewport
        anchors.fill: parent
        anchors.leftMargin: root.leftPadding
        anchors.rightMargin: root.rightPadding
        clip: true
        visible: root.masked
        ListView {
            id: symbols
            anchors.fill: parent
            orientation: ListView.Horizontal
            interactive: false
            model: dots
            header: Item {
                width: Math.max(0, (symbols.width - dots.count * root.dp(14)) / 2)
                height: symbols.height
                Behavior on width {
                    enabled: !Motion.reducedMotion
                    NumberAnimation {
                        duration: root.motion.duration(root.motion.durationMedium1)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root.motion.easingEmphasizedDecelerate
                    }
                }
            }
            footer: Item {
                width: Math.max(0, (symbols.width - dots.count * root.dp(14)) / 2)
                height: symbols.height
            }
            delegate: Item {
                id: symbol
                required property string shapeName
                required property int revision
                width: root.dp(14)
                height: symbols.height
                PasswordShapeDot {
                    id: dot
                    dotColor: root.dotColor
                    motion: root.motion
                    unitScale: root.unitScale
                    anchors.centerIn: parent
                    shapeName: symbol.shapeName
                    revision: symbol.revision
                }
                ListView.onRemove: {
                    dot.freeze();
                    const point = symbol.mapToItem(pipViewport, 0, 0);
                    departingPip.createObject(pipViewport, {
                        x: point.x, y: point.y,
                        width: symbol.width, height: symbol.height,
                        savedShape: dot.shapeName,
                        savedGrowth: 1, savedMorph: 1,
                        savedColor: dot.dotColor
                    });
                }
            }
            displaced: Transition {
                NumberAnimation {
                    property: "x"
                    duration: root.motion.duration(root.motion.durationMedium1)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.motion.easingEmphasizedDecelerate
                }
            }
        }
    }
    Component {
        id: departingPip
        Item {
            id: departure
            property string savedShape
            property real savedGrowth
            property real savedMorph
            property color savedColor
            PasswordShapeDot {
                id: departingDot
                anchors.centerIn: parent
                motion: root.motion
                unitScale: root.unitScale
                shapeName: departure.savedShape
                dotColor: departure.savedColor
            }
            Component.onCompleted: {
                departingDot.freeze();
                departingDot.morph = savedMorph;
                departingDot.growth = savedGrowth;
                disappear.start();
            }
            ParallelAnimation {
                id: disappear
                NumberAnimation {
                    target: departure; properties: "scale,opacity"; to: 0
                    duration: root.motion.duration(root.motion.durationMedium1)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.motion.easingEmphasizedAccelerate
                }
                onFinished: departure.destroy()
            }
        }
    }
    onCursorPositionChanged: Qt.callLater(() => {
        if (dots.count > 0 && dots.count * root.dp(14) > symbols.width)
            symbols.positionViewAtIndex(Math.max(0, cursorPosition - 1), ListView.Contain);
    })
}
