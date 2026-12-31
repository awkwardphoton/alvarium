import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One step of the install: waiting, running, done or failed.
RowLayout {
    id: root
    property var task
    readonly property string status: task.state
    Layout.fillWidth: true
    spacing: Units.dp(16)
    Accessible.role: Accessible.ListItem
    Accessible.name: task.title + ", " + status

    Item {
        Layout.preferredWidth: Units.dp(32)
        Layout.preferredHeight: Units.dp(32)
        UI.LoadingIndicator {
            anchors.centerIn: parent
            size: Units.dp(24)
            running: root.status === "running"
            visible: running
        }
        UI.MaterialIcon {
            anchors.centerIn: parent
            visible: root.status !== "running"
            icon: root.status === "done" ? "check_circle" : root.status === "failed" ? "error" : "radio_button_unchecked"
            fill: root.status === "pending" ? 0 : 1
            color: root.status === "done" ? UI.Theme.primary : root.status === "failed" ? UI.Theme.error : UI.Theme.outline
            scale: root.status === "pending" ? 0.85 : 1
            Behavior on scale {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
            }
        }
    }
    UI.TypeText {
        Layout.fillWidth: true
        text: root.task.title
        typescale: root.status === "running" ? Typography.title.medium : Typography.body.large
        color: root.status === "pending" ? UI.Theme.onSurfaceVariant : root.status === "failed" ? UI.Theme.error : UI.Theme.onSurface
        wrapMode: Text.Wrap
    }
    UI.MaterialIcon {
        visible: root.task.root
        icon: "admin_panel_settings"
        iconSize: Units.dp(18)
        color: UI.Theme.onSurfaceVariant
    }
}
