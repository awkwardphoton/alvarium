import QtQuick
import "../.."
import "../../components" as UI

// One synced line. The line being sung is full size; its neighbours shrink
// and fade with distance.
UI.TypeText {
    id: root
    required property int index
    required property var modelData
    property int currentIndex: -1
    property color foreground: UI.Theme.onSurface
    // While the reader scrolls freely, every line stays readable.
    property bool following: true
    property bool seekable: false
    signal seekRequested(int timeMs)
    // Before the first line (currentIndex -1) the first line is one away, waiting.
    readonly property int distance: Math.abs(index - currentIndex)
    readonly property bool current: index === currentIndex
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial

    text: modelData.text !== "" ? modelData.text : "♪"
    typescale: current ? Typography.emphasized.title.large : Typography.title.large
    wrapMode: Text.Wrap
    color: foreground
    transformOrigin: Item.Left
    scale: current ? 1 : 0.84
    opacity: current ? 1 : !following ? 0.6 : distance === 1 ? 0.55 : distance === 2 ? 0.25 : 0
    Behavior on opacity {
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    }
    Behavior on scale {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.001 }
    }
    // Tap a line to play from it.
    HoverHandler { enabled: root.seekable; cursorShape: Qt.PointingHandCursor }
    TapHandler { enabled: root.seekable; onTapped: root.seekRequested(root.modelData.time_ms) }
}
