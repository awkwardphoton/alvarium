pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The Alvarium ISO's options: time zone, login screen and the optional parts.
// Every core and recommended package is installed either way.
ScrollPage {
    id: root
    property var installer
    readonly property var report: installer.report
    readonly property var zones: report && report.timezones ? report.timezones : ["UTC"]
    readonly property var optional: report ? report.packages.filter(item => item.group === "optional") : []
    readonly property var gpus: report && report.gpus ? report.gpus : []

    icon: "tune"
    art: "options"
    title: "Options"
    subtitle: "Alvarium's core and recommended packages are always installed. Choose the rest here."

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow {
            title: "Time zone"
            description: "Used for the clock. You can change it later with timedatectl."
            UI.ComboBox {
                objectName: "installerTimezone"
                Layout.preferredWidth: Units.dp(280)
                model: root.zones
                currentIndex: Math.max(0, root.zones.indexOf(root.installer.timezone))
                onActivated: index => root.installer.timezone = root.zones[index]
            }
        }
        UI.SettingsRow {
            title: "Graphics"
            description: root.gpus.indexOf("nvidia") >= 0 ? "An NVIDIA card was found, so the NVIDIA driver (nvidia-open) is installed too."
                : root.gpus.length ? "Open-source drivers for " + root.gpus.map(gpu => gpu === "amd" ? "AMD" : gpu === "intel" ? "Intel" : gpu).join(" and ") + "."
                : "Open-source drivers (Mesa)."
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Login screen"; description: "SDDM with the Alvarium theme. Choose Hyprland in its session list." }
        OptionRow {
            title: "Follow my wallpaper and colors"
            description: "The login screen updates when your wallpaper or colors change."
            checked: root.installer.loginSync
            onToggled: on => root.installer.loginSync = on
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Alvarium Assistant"; description: "Chat, and the magic pointer (Super+G): ask about anything on screen." }
        OptionRow {
            objectName: "installerAssistant"
            title: "Enable the Alvarium Assistant and magic pointer"
            description: "Downloads KoboldCpp (" + (root.gpus.indexOf("nvidia") >= 0 ? "the CUDA build" : "the Vulkan build") + ") to run a model on this computer. Add a .gguf model to ~/.local/share/alvarium/models later."
            checked: root.installer.assistantEnabled
            onToggled: on => root.installer.assistantEnabled = on
        }
        OptionRow {
            objectName: "installerMuse"
            title: "Set up the Muse gadget"
            description: "Lets Muse on your phone reach this desktop, and lets the Assistant use Muse as its model. Downloads Meta's muse-gadget-sdk."
            checked: root.installer.museEnabled
            onToggled: on => root.installer.museEnabled = on
        }
        UI.Reveal {
            Layout.fillWidth: true
            Layout.preferredHeight: shown ? implicitHeight : 0
            Behavior on Layout.preferredHeight { NumberAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
            implicitHeight: tokenField.implicitHeight
            shown: root.installer.museEnabled
            UI.TextField {
                id: tokenField
                objectName: "installerMuseToken"
                width: parent.width
                label: "Muse SDK token (optional)"
                text: root.installer.museToken
                supportingText: "From gadgets.muse.ai. Leave it empty to add it later with scripts/muse-gadget token. Pair your phone after the first start."
                onTextEdited: root.installer.museToken = text
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Apps and cursors" }
        OptionRow {
            title: "Add Alvarium apps to the app launcher"
            description: "Nebula Music, Alvarium Files, Alvarium Player, Alvarium Studio and Kids Space."
            checked: root.installer.launchers
            onToggled: on => root.installer.launchers = on
        }
        OptionRow {
            title: "Install Alvarium Cursors"
            description: "Pick them in Settings to use them."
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
                title: modelData.purpose
                description: modelData.path
                checked: !!root.installer.venvChoices[modelData.id]
                onToggled: on => root.installer.venvChoices = root.installer.toggled(root.installer.venvChoices, modelData.id, on)
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow { title: "Optional packages" }
        Repeater {
            model: root.optional
            OptionRow {
                required property var modelData
                title: modelData.purpose
                description: modelData.name
                checked: !!root.installer.packageChoices[modelData.name]
                onToggled: on => root.installer.packageChoices = root.installer.toggled(root.installer.packageChoices, modelData.name, on)
            }
        }
    }
}
