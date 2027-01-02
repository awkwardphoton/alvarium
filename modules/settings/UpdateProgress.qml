import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../../LiveNotifications.js" as Live

// An update's progress from its state file: its steps, the latest log line
// while it runs, then how it went and anything left to do.
ColumnLayout {
    id: root
    property var update: ({})
    readonly property bool running: update.state === "running"
    readonly property bool failed: update.state === "failed"
    spacing: Units.dp(8)

    UI.Progress {
        Layout.fillWidth: true
        style: "linear"
        // The same progress the live notification shows.
        readonly property var bar: Live.progress(root.update.progress)
        behaviour: (bar?.value ?? -1) >= 0 ? "determinate" : "indeterminate"
        value: Math.max(0, bar?.value ?? 0)
        visible: opacity > 0
        opacity: root.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
    }
    Repeater {
        model: root.update.steps ?? []
        delegate: RowLayout {
            id: stepRow
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: Units.dp(12)
            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
            UI.MaterialIcon {
                icon: stepRow.modelData.state === "done" ? "check_circle" : stepRow.modelData.state === "failed" ? "error" : "progress_activity"
                iconSize: Units.dp(20)
                color: stepRow.modelData.state === "failed" ? UI.Theme.error : stepRow.modelData.state === "done" ? UI.Theme.primary : UI.Theme.onSurfaceVariant
                RotationAnimation on rotation {
                    running: stepRow.modelData.state === "running" && !Motion.reducedMotion
                    from: 0; to: 360; loops: Animation.Infinite; duration: Motion.durationExtraLong4
                }
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: stepRow.modelData.text
                typescale: Typography.body.medium
                color: UI.Theme.onSurface
                wrapMode: Text.Wrap
            }
        }
    }
    UI.TypeText {
        objectName: "updateLogLine"
        Layout.fillWidth: true
        visible: root.running && text.length > 0
        text: (root.update.log ?? []).filter(line => line.trim().length > 0).slice(-1)[0] ?? ""
        typescale: Typography.body.small
        color: UI.Theme.onSurfaceVariant
        elide: Text.ElideRight
        maximumLineCount: 1
    }
    UI.TypeText {
        objectName: "updateMessage"
        Layout.fillWidth: true
        visible: !root.running && text.length > 0
        text: root.update.message ?? ""
        typescale: Typography.body.medium
        color: root.failed ? UI.Theme.error : UI.Theme.onSurface
        wrapMode: Text.Wrap
    }
    Repeater {
        model: root.running ? [] : (root.update.notes ?? [])
        delegate: RowLayout {
            id: noteRow
            required property string modelData
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon { icon: "info"; iconSize: Units.dp(20); color: UI.Theme.onSurfaceVariant; Layout.alignment: Qt.AlignTop }
            UI.TypeText {
                Layout.fillWidth: true
                text: noteRow.modelData
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }
}
