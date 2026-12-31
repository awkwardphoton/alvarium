import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

Item {
    id: root
    property var installer
    readonly property var backend: installer.backend
    readonly property bool test: backend.dryRun || backend.prefix.length > 0
    readonly property var plan: backend.lastPlan || {}
    readonly property var nextSteps: {
        const steps = [];
        if (test) return [{icon: "science", text: "This was a test. Run scripts/alvarium-installer without --dry-run or --prefix to install for real."}];
        if (installer.systemMode) return [
            {icon: "usb_off", text: "Take out the install USB stick, then press Restart."},
            {icon: "login", text: "Sign in as " + (plan.user ? plan.user.login : "you") + (plan.login === "sddm" ? ", with Hyprland chosen in the session list." : ".")},
            {icon: "keyboard", text: "Super+Q opens a terminal, Super+L locks, and Super+Shift+R reloads Alvarium."}
        ];
        if (plan.hypr && plan.hypr !== "keep") steps.push({icon: "logout", text: "Log out and back in to Hyprland to start Alvarium."});
        else steps.push({icon: "refresh", text: "Press Super+Shift+R to reload Alvarium, or log out and back in."});
        if (plan.system && plan.system.enabled) steps.push({icon: "login", text: "At the login screen, choose the Alvarium session."});
        if (plan.login && plan.login !== "none") steps.push({icon: "restart_alt", text: "The new login screen appears after the next restart."});
        if (plan.cursors) steps.push({icon: "arrow_selector_tool", text: "Choose Alvarium Cursors in Settings to use them."});
        return steps;
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - Units.dp(80), Units.dp(560))
        spacing: Units.dp(20)
        ShapeArt {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(Units.dp(220), root.height * 0.3)
            Layout.preferredHeight: Layout.preferredWidth
            kind: root.visible ? (root.test ? "review" : "finish") : ""
            animate: root.visible
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: root.test ? "Test complete" : "All done! Alvarium is ready."
            typescale: Typography.headline.large
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }
        UI.SettingsSection {
            Layout.fillWidth: true
            Repeater {
                model: root.nextSteps
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Units.dp(16)
                    UI.MaterialIcon { icon: modelData.icon; color: UI.Theme.primary }
                    UI.TypeText { Layout.fillWidth: true; text: modelData.text; typescale: Typography.body.large; wrapMode: Text.Wrap }
                }
            }
        }
    }
}
