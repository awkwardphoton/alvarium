import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The Alvarium ISO's root password step: a password for the root account, kept
// apart from yours, for recovery and the emergency shell.
ScrollPage {
    id: root
    property var installer

    icon: "shield_person"
    art: "account"
    title: "Root password"
    subtitle: "The root account is the system's own administrator. Its password unlocks the emergency shell if the system ever fails to start. Day to day, sudo asks for your own password."

    UI.TextField {
        objectName: "installerRootPassword"
        Layout.fillWidth: true
        label: "Root password"
        echoMode: TextInput.Password
        text: root.installer.rootPassword
        error: root.installer.rootPassword.length > 0 && root.installer.rootPassword === root.installer.password
        supportingText: error ? "Use a different password from your own." : "Keep it somewhere safe: you'll need it most when something has gone wrong."
        onTextEdited: root.installer.rootPassword = text
    }
    UI.TextField {
        objectName: "installerRootPasswordAgain"
        Layout.fillWidth: true
        label: "Root password again"
        echoMode: TextInput.Password
        text: root.installer.rootPasswordAgain
        error: root.installer.rootPasswordAgain.length > 0 && root.installer.rootPasswordAgain !== root.installer.rootPassword
        supportingText: error ? "The passwords don't match." : ""
        onTextEdited: root.installer.rootPasswordAgain = text
    }
}
