pragma ComponentBehavior: Bound
import QtQuick
import "../.."
import "../../components" as UI
import "../../LiveNotifications.js" as Live

// A live notification in the top bar: its symbol, a few characters, and the
// pill itself filling up as it goes. Clicking it opens the notification shade.
UI.StatusPill {
    id: root
    required property string liveId
    property bool filledBar: false
    // Keep the last record while the chip goes away.
    property var record: LiveNotifications.records[liveId] ?? null
    readonly property var live: record ?? ({title: "", text: "", icon: "", state: "live", progress: null})
    readonly property bool failed: live.state === "failed"
    readonly property bool ended: live.state !== "live"
    readonly property real value: ended ? 1 : (live.progress?.value ?? 1)
    readonly property bool indeterminate: !ended && value < 0
    readonly property color container: failed ? Colors.errorContainer : filledBar ? Colors.darkPrimaryContainer : Colors.primaryContainer
    readonly property color accent: failed ? Colors.error : filledBar ? Colors.darkPrimary : Colors.primary
    readonly property color full: Qt.tint(container, Qt.alpha(accent, 0.28))
    property real shown: Math.max(0, value)
    Behavior on shown {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    // The middle of the band that sweeps across while the end isn't known.
    property real sweep: 0
    NumberAnimation on sweep {
        running: root.indeterminate && root.visible && !Motion.reducedMotion
        from: -0.3; to: 1.3; loops: Animation.Infinite
        duration: 2 * Motion.durationExtraLong4
    }
    objectName: "liveChip-" + liveId
    text: Live.chipText(live)
    symbol: failed ? "error" : ended ? "check_circle" : live.icon
    iconSize: Units.trayIconSize
    iconTextSpacing: text.length > 0 ? Units.dp(6) : 0
    textColor: failed ? Colors.onErrorContainer : filledBar ? Colors.darkOnPrimaryContainer : Colors.onPrimaryContainer
    leadingIconColor: textColor
    Accessible.name: [live.title, live.text, Live.chipText(live)].filter(part => part).join(", ") + ". Open notifications"
    Component.onCompleted: if (!Motion.reducedMotion) enter.start()
    ParallelAnimation {
        id: enter
        NumberAnimation { target: root; property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        NumberAnimation { target: root; property: "scale"; from: 0.8; to: 1; duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    topInset: 0
    bottomInset: 0
    background: Rectangle {
        radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            // Filled up to `shown` with a hard edge, or a soft band at `sweep`.
            GradientStop { position: root.indeterminate ? Math.max(0, Math.min(1, root.sweep - 0.3)) : 0; color: root.indeterminate ? root.container : root.full }
            GradientStop { position: Math.max(0, Math.min(1, root.indeterminate ? root.sweep : root.shown)); color: root.shown > 0 || root.indeterminate ? root.full : root.container }
            GradientStop { position: Math.max(0, Math.min(1, root.indeterminate ? root.sweep + 0.3 : root.shown + 0.001)); color: root.shown >= 1 && !root.indeterminate ? root.full : root.container }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.textColor
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
        }
        UI.FocusRing { targetRadius: parent.radius; shown: root.visualFocus }
    }
    StyledToolTip {
        topBar: true
        visible: root.hovered
        text: [root.live.title, root.live.text].filter(part => part).join(" · ")
    }
}
