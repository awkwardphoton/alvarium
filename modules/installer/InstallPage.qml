pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

ScrollPage {
    id: root
    property var installer
    readonly property var backend: installer.backend
    readonly property int total: backend.tasks.length
    readonly property bool failed: backend.finished && !backend.succeeded
    property bool showLog: false
    onFailedChanged: if (failed) showLog = true

    icon: "download"
    art: root.failed ? "" : root.backend.finished ? "finish" : "busy"
    title: root.failed ? "Something went wrong" : root.backend.finished ? (root.backend.dryRun || root.backend.prefix ? "Test install finished" : "Installed") : "Installing Alvarium"
    subtitle: root.failed ? root.backend.message
        : root.backend.finished ? root.backend.message
        : root.total ? root.backend.doneCount + " of " + root.total + " done" : "Starting…"
    UI.Progress {
        objectName: "installerProgress"
        Layout.fillWidth: true
        shape: root.backend.finished ? "flat" : "wavy"
        behaviour: root.total ? "determinate" : "indeterminate"
        value: root.total ? root.backend.doneCount / root.total : 0
        progressColor: root.failed ? UI.Theme.error : UI.Theme.primary
    }
    UI.SettingsSection {
        Layout.fillWidth: true
        visible: root.total > 0
        Repeater {
            model: root.backend.tasks
            TaskRow {
                required property var modelData
                task: modelData
            }
        }
    }
    // What to do about a failure.
    UI.Reveal {
        Layout.fillWidth: true
        Layout.preferredHeight: shown ? implicitHeight : 0
        implicitHeight: failureActions.implicitHeight
        shown: root.failed
        RowLayout {
            id: failureActions
            width: parent.width
            spacing: Units.dp(12)
            UI.Button {
                objectName: "installerRetry"
                variant: "filled"
                symbol: "refresh"
                text: "Try again"
                onClicked: root.backend.retry()
            }
            UI.Button {
                variant: "outlined"
                symbol: "tune"
                text: "Change options"
                onClicked: root.installer.go(root.installer.steps.findIndex(item => item.id === "options"))
            }
            Item { Layout.fillWidth: true }
        }
    }
    UI.Button {
        variant: "text"
        symbol: root.showLog ? "expand_less" : "expand_more"
        text: root.showLog ? "Hide details" : "Show details"
        onClicked: root.showLog = !root.showLog
    }
    UI.Reveal {
        Layout.fillWidth: true
        Layout.preferredHeight: shown ? Units.dp(280) : 0
        Behavior on Layout.preferredHeight { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        shown: root.showLog
        Rectangle {
            anchors.fill: parent
            radius: Units.dp(16)
            color: UI.Theme.surfaceContainerHighest
            ListView {
                id: logView
                objectName: "installerLog"
                anchors.fill: parent
                anchors.margins: Units.dp(12)
                clip: true
                model: root.backend.logLines
                onCountChanged: positionViewAtEnd()
                delegate: Text {
                    required property var modelData
                    width: logView.width
                    text: modelData.text
                    font.family: "monospace"
                    font.pixelSize: Units.dp(12)
                    color: modelData.id === root.backend.failedTask && root.failed ? UI.Theme.error : UI.Theme.onSurfaceVariant
                    wrapMode: Text.WrapAnywhere
                }
            }
        }
    }
}
