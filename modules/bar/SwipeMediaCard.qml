import QtQuick
import "../.."

// The notification shade's media card. Swipe it sideways, or press Delete
// while it has focus, to put it away; it collapses, and comes back on its own
// when another track or player comes on, or a paused track plays again
// (NowPlaying.dismiss).
Item {
    id: root
    property real swipeOffset: 0
    property bool dismissing: false
    readonly property bool shown: !NowPlaying.dismissed
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    property alias tile: tile

    implicitHeight: shown ? tile.implicitHeight : 0
    visible: implicitHeight > 0.5
    clip: true
    Behavior on implicitHeight {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
    // Coming back slides in from where it left.
    onShownChanged: if (shown) { dismissing = false; settling.stop(); swipeOffset = 0; }

    function dismiss() {
        if (dismissing) return;
        settling.stop();
        dismissing = true;
        settling.to = swipeOffset < 0 ? -width : width;
        settling.start();
    }
    function finishSwipe() {
        settling.stop();
        dismissing = Math.abs(swipeOffset) > width * 0.25;
        settling.to = dismissing ? (swipeOffset < 0 ? -width : width) : 0;
        settling.start();
    }

    NowPlayingTile {
        id: tile
        objectName: "shadeMediaCard"
        width: root.width
        height: implicitHeight
        enabled: !root.dismissing
        transform: Translate { x: root.swipeOffset }
        opacity: Math.max(0, 1 - Math.abs(root.swipeOffset) / Math.max(1, root.width))
        Keys.onDeletePressed: root.dismiss()
        Accessible.description: "Swipe sideways or press Delete to put it away"
        DragHandler {
            target: null
            acceptedButtons: Qt.LeftButton
            yAxis.enabled: false
            // Leave short drags to the seek slider and buttons.
            dragThreshold: Units.dp(12)
            onActiveTranslationChanged: if (active) root.swipeOffset = activeTranslation.x
            onActiveChanged: {
                if (active) { settling.stop(); root.dismissing = false; }
                else root.finishSwipe();
            }
            onCanceled: { root.dismissing = false; settling.to = 0; settling.restart(); }
        }
    }
    NumberAnimation {
        id: settling
        target: root
        property: "swipeOffset"
        duration: Motion.duration(Motion.durationShort4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root.dismissing ? Motion.easingEmphasizedAccelerate : Motion.easingEmphasizedDecelerate
        onFinished: if (root.dismissing) NowPlaying.dismiss()
    }
}
