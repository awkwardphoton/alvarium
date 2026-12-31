pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

ScrollPage {
    id: root
    property var installer
    readonly property var report: installer.report
    readonly property string hyprState: installer.hyprState
    readonly property string displayManager: report ? report.displayManager : ""

    icon: "tune"
    art: "options"
    title: "Options"
    subtitle: "Choose what to set up. You can run the installer again later to add more."

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow {
            title: "Hyprland"
            description: root.hyprState === "missing" ? "You don't have a Hyprland config yet."
                : root.hyprState === "alvarium" ? "Your Hyprland config already starts Alvarium."
                : "You have your own Hyprland config, and it doesn't start Alvarium from here."
        }
        OptionRow {
            visible: root.hyprState === "missing"
            title: "Write a Hyprland config for Alvarium"
            description: "Starts the shell and wallpapers, with Alvarium's keys: Super+L locks, Super+Shift+R reloads."
            checked: root.installer.writeHypr
            onToggled: on => root.installer.writeHypr = on
        }
        OptionRow {
            objectName: "installerReplaceHypr"
            visible: root.hyprState !== "missing"
            title: root.hyprState === "alvarium" ? "Replace it with a fresh copy" : "Replace it with Alvarium's"
            description: "Your current " + (root.report ? root.report.hypr.path : "config") + " is kept as a dated backup beside it."
            checked: root.installer.replaceHypr
            onToggled: on => root.installer.replaceHypr = on
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Apps and cursors" }
        OptionRow {
            title: "Add Alvarium apps to your app launcher"
            description: "Nebula Music, Alvarium Files, Alvarium Player, Alvarium Studio and Kids Space."
            checked: root.installer.launchers
            onToggled: on => root.installer.launchers = on
        }
        OptionRow {
            title: "Install Alvarium Cursors"
            description: "Builds the cursor theme into ~/.local/share/icons. Pick it in Settings to use it."
            checked: root.installer.cursors
            onToggled: on => root.installer.cursors = on
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Python environments"; description: "Helpers with their own Python packages, kept beside Alvarium." }
        Repeater {
            model: root.report ? root.report.venvs : []
            OptionRow {
                required property var modelData
                title: modelData.purpose + (modelData.ready ? " (ready; update it)" : "")
                description: modelData.path
                checked: !!root.installer.venvChoices[modelData.id]
                onToggled: on => root.installer.venvChoices = root.installer.toggled(root.installer.venvChoices, modelData.id, on)
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow {
            title: "Login screen"
            description: root.displayManager ? "Now: " + root.displayManager + ". Changes take effect at the next boot; this session keeps running." : "No login screen is enabled now."
        }
        RadioRow {
            title: "Keep the current one"
            checked: root.installer.login === "none"
            onChosen: root.installer.login = "none"
        }
        RadioRow {
            objectName: "installerLoginSddm"
            title: "Alvarium theme for SDDM"
            description: "Installs SDDM with the Alvarium theme." + (root.displayManager && root.displayManager !== "sddm" ? " Not possible while " + root.displayManager + " is enabled." : "")
            enabled: !root.displayManager || root.displayManager === "sddm"
            opacity: enabled ? 1 : 0.5
            checked: root.installer.login === "sddm"
            onChosen: if (enabled) root.installer.login = "sddm"
        }
        RadioRow {
            title: "Alvarium greeter (greetd)"
            description: "Alvarium's own login screen, run by greetd. SDDM stays installed as a fallback."
            enabled: !root.displayManager || root.displayManager === "sddm" || root.displayManager === "greetd"
            opacity: enabled ? 1 : 0.5
            checked: root.installer.login === "greeter"
            onChosen: if (enabled) root.installer.login = "greeter"
        }
        UI.Reveal {
            Layout.fillWidth: true
            Layout.preferredHeight: shown ? implicitHeight : 0
            Behavior on Layout.preferredHeight { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
            implicitHeight: syncRow.implicitHeight
            shown: root.installer.login === "sddm"
            OptionRow {
                id: syncRow
                width: parent.width
                title: "Follow my wallpaper and colors"
                description: "The login screen updates when your wallpaper or colors change."
                checked: root.installer.loginSync
                onToggled: on => root.installer.loginSync = on
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Everyone on this computer" }
        OptionRow {
            objectName: "installerSystemWide"
            title: "Install Alvarium for every account"
            description: "Copies Alvarium to /opt/alvarium and adds an Alvarium login session: the full desktop for grown-ups, Kids Space for children."
                + (root.report && root.report.installed.system ? " Already installed; this updates the copy." : "")
            checked: root.installer.systemWide
            onToggled: on => root.installer.systemWide = on
        }
        UI.Reveal {
            Layout.fillWidth: true
            Layout.preferredHeight: shown ? implicitHeight : 0
            Behavior on Layout.preferredHeight { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
            implicitHeight: childList.implicitHeight
            shown: root.installer.systemWide && !!root.report && root.report.accounts.length > 0
            ColumnLayout {
                id: childList
                width: parent.width
                spacing: 0
                UI.TypeText {
                    Layout.fillWidth: true
                    Layout.leftMargin: Units.dp(52)
                    text: "Tick the accounts that belong to children."
                    typescale: Typography.body.medium
                    color: UI.Theme.onSurfaceVariant
                }
                Repeater {
                    model: root.report ? root.report.accounts : []
                    OptionRow {
                        required property var modelData
                        Layout.leftMargin: Units.dp(40)
                        title: modelData.fullName + " (" + modelData.user + ") is a child"
                        checked: !!root.installer.childAccounts[modelData.user]
                        onToggled: on => root.installer.childAccounts = root.installer.toggled(root.installer.childAccounts, modelData.user, on)
                    }
                }
            }
        }
    }
}
