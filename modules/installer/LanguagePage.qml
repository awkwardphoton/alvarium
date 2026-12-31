import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The Alvarium ISO's language and keyboard step. The keyboard applies here at
// once, so the Wi-Fi password and your own password type as they will later.
ScrollPage {
    id: root
    property var installer
    readonly property var report: installer.report
    readonly property var locales: report && report.locales ? report.locales : []
    readonly property var keyboards: report && report.keyboards ? report.keyboards : []
    function indexOf(list, id) { return Math.max(0, list.findIndex(item => item.id === id)); }

    icon: "language"
    art: "language"
    title: "Language and keyboard"
    subtitle: "The language sets how dates, times and numbers look, and the language of apps that have it. Alvarium itself is in English."

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.SettingsRow {
            title: "Language"
            description: "Your region's formats."
            UI.ComboBox {
                objectName: "installerLocale"
                Layout.preferredWidth: Units.dp(300)
                model: root.locales
                textRole: "name"
                currentIndex: root.indexOf(root.locales, root.installer.locale)
                onActivated: index => root.installer.setLocale(root.locales[index].id)
            }
        }
        UI.SettingsRow {
            title: "Keyboard"
            description: "Used everywhere: the login screen, Hyprland and the console."
            UI.ComboBox {
                objectName: "installerKeyboard"
                Layout.preferredWidth: Units.dp(300)
                model: root.keyboards
                textRole: "name"
                currentIndex: root.indexOf(root.keyboards, root.installer.keyboard)
                onActivated: index => root.installer.setKeyboard(root.keyboards[index].id)
            }
        }
    }

    UI.TextField {
        Layout.fillWidth: true
        label: "Try your keyboard here"
        supportingText: root.installer.keyboardOptions.indexOf("alt_shift") >= 0
            ? "Alt+Shift switches between US and this layout." : "Nothing typed here is kept."
    }
}
