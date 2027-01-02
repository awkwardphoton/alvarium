pragma ComponentBehavior: Bound
import QtQuick
import "../.."
import "../../components" as UI
import "../../LiveNotifications.js" as Live

// A live notification's bar: one piece per segment, filled up to the value,
// with the tracker symbol riding the end. Without a value it is the usual
// indeterminate bar.
Item {
    id: root
    property var progress: null
    readonly property bool determinate: (progress?.value ?? -1) >= 0
    readonly property var segments: progress?.segments ?? []
    readonly property string tracker: progress?.tracker ?? ""
    readonly property real thickness: Units.dp(8)
    readonly property real gap: Units.dp(4)
    property real shown: Math.max(0, progress?.value ?? 0)
    Behavior on shown {
        enabled: root.determinate && root.visible && !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    implicitHeight: Units.dp(24)
    Accessible.role: Accessible.ProgressBar
    Accessible.name: "Progress"
    Accessible.description: determinate ? Math.round(progress.value * 100) + "%" : "In progress"

    UI.Progress {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        visible: !root.determinate
        behaviour: "indeterminate"
        thickness: root.thickness
        Accessible.ignored: true
    }
    Repeater {
        model: root.determinate ? Math.max(1, root.segments.length) : 0
        delegate: Rectangle {
            id: segment
            required property int index
            readonly property var part: Live.layout(root.segments, root.shown, root.width, root.gap)[index] ?? {x: 0, width: 0, filled: 0}
            x: part.x
            y: (root.height - height) / 2
            width: part.width
            height: root.thickness
            radius: height / 2
            color: UI.Theme.secondaryContainer
            Rectangle {
                width: Math.max(segment.part.filled > 0 ? height : 0, segment.width * segment.part.filled)
                height: parent.height
                radius: height / 2
                color: UI.Theme.primary
            }
        }
    }
    Rectangle {
        visible: root.determinate && root.tracker.length > 0
        anchors.verticalCenter: parent.verticalCenter
        width: Units.dp(24)
        height: width
        radius: width / 2
        x: Math.max(0, Math.min(root.width - width, Live.head(root.segments, root.shown, root.width, root.gap) - width / 2))
        color: UI.Theme.primary
        UI.MaterialIcon {
            anchors.centerIn: parent
            icon: root.tracker
            iconSize: Units.dp(16)
            color: UI.Theme.onPrimary
        }
    }
}
