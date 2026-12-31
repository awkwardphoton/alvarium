pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

ScrollPage {
    id: root
    property var installer
    readonly property var backend: installer.backend
    // Refreshed each time the page is shown.
    property var lines: []
    // On the ISO everything runs as root anyway, so nothing is marked there.
    readonly property bool marks: !installer.systemMode
    readonly property bool needsAdmin: marks && lines.some(line => line.root)
    onVisibleChanged: if (visible) lines = installer.summary()

    icon: "checklist"
    art: "review"
    title: "Ready to install"
    subtitle: root.lines.length === 0 ? "Nothing is selected, so there is nothing to do. Go back to choose something." : "This is everything that will happen."
    UI.SettingsSection {
        Layout.fillWidth: true
        visible: root.lines.length > 0
        Repeater {
            model: root.lines
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Units.dp(16)
                UI.MaterialIcon { icon: modelData.icon; color: UI.Theme.primary }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: modelData.text
                    typescale: Typography.body.large
                    wrapMode: Text.Wrap
                }
                UI.MaterialIcon {
                    visible: root.marks && modelData.root
                    icon: "admin_panel_settings"
                    iconSize: Units.dp(20)
                    color: UI.Theme.onSurfaceVariant
                }
            }
        }
    }
    footer: RowLayout {
        Layout.fillWidth: true
        visible: root.needsAdmin
        spacing: Units.dp(12)
        UI.MaterialIcon { icon: "admin_panel_settings"; iconSize: Units.dp(20); color: UI.Theme.onSurfaceVariant }
        UI.TypeText {
            Layout.fillWidth: true
            text: root.backend.dryRun || root.backend.prefix
                ? "Marked steps need an administrator. In this test they are only described."
                : "Marked steps need an administrator. You'll be asked for the password once, before they start."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
    }
}
