import QtQuick
import ".."

Item {
    id: root
    default property alias content: surface.data
    property var viewKey: ""
    property int direction: 1
    property bool motionEnabled: !Motion.reducedMotion
    property real travelDistance: Math.min(Units.dp(48), width * 0.08)
    readonly property bool running: motion.running
    property bool ready: false
    property bool pending: false
    clip: true

    Component.onCompleted: ready = true
    onViewKeyChanged: if (ready) schedule()
    onVisibleChanged: {
        if (visible && ready) schedule();
        else if (!visible) finish();
    }
    onMotionEnabledChanged: if (!motionEnabled) finish()

    function schedule() {
        if (pending) return;
        pending = true;
        Qt.callLater(begin);
    }
    function begin() {
        pending = false;
        if (!visible || !motionEnabled || !ready) return;
        const continuing = motion.running;
        motion.stop();
        // Rapid page changes continue from the current visual position.
        if (!continuing) {
            pan.x = travelDistance * (Qt.application.layoutDirection === Qt.RightToLeft ? -direction : direction);
            surface.opacity = 0;
        }
        motion.start();
    }
    function finish() {
        motion.stop();
        pan.x = 0;
        surface.opacity = 1;
    }
    Item {
        id: surface
        objectName: "transitionSurface"
        anchors.fill: parent
        transform: Translate { id: pan }
    }
    ParallelAnimation {
        id: motion
        NumberAnimation {
            target: pan
            property: "x"
            to: 0
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
        }
        NumberAnimation {
            target: surface
            property: "opacity"
            to: 1
            duration: Motion.duration(Motion.durationMedium2)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
        }
    }
}
