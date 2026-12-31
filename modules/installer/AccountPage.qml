import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../login" as Login

// The Alvarium ISO's account step: your name, login name, password and photo,
// for the account the new system gets. It can use sudo.
ScrollPage {
    id: root
    property var installer
    signal choosePhoto()

    icon: "account_circle"
    art: "account"
    title: "You"
    subtitle: "Your account on the new system. Alvarium shows your name and photo on the lock screen and the login screen."
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Units.dp(12)
        spacing: Units.dp(40)

        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: Units.dp(16)
            Login.UserAvatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Units.dp(176)
                Layout.preferredHeight: Units.dp(176)
                imageSource: root.installer.currentPhoto
                displayName: root.installer.trimmedName || root.installer.loginName
                hoverActive: avatarHover.hovered
                activeShape: "very-sunny"
                HoverHandler { id: avatarHover }
                TapHandler { onTapped: root.choosePhoto() }
            }
            UI.Button {
                Layout.alignment: Qt.AlignHCenter
                variant: "tonal"
                symbol: "add_a_photo"
                text: root.installer.hasNewPhoto ? "Change photo" : "Choose a photo"
                onClicked: root.choosePhoto()
            }
            DefaultPhotos { Layout.alignment: Qt.AlignHCenter; installer: root.installer }
            UI.Button {
                Layout.alignment: Qt.AlignHCenter
                visible: root.installer.hasNewPhoto
                variant: "text"
                text: "No photo"
                onClicked: root.installer.photo = ""
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Units.dp(16)
            UI.TextField {
                objectName: "installerFullName"
                Layout.fillWidth: true
                label: "Your name"
                text: root.installer.profileName
                maximumCharacters: 64
                error: !root.installer.nameValid
                supportingText: error ? "Names can't contain : , = or \\" : "How Alvarium greets you."
                onTextEdited: root.installer.setFullName(text)
            }
            UI.TextField {
                objectName: "installerLoginName"
                Layout.fillWidth: true
                label: "Login name"
                text: root.installer.loginName
                maximumCharacters: 32
                error: root.installer.loginName.length > 0 && !root.installer.loginValid
                supportingText: error ? "Lower case letters, digits, - and _, starting with a letter." : "Your home folder is /home/" + (root.installer.loginName || "…") + "."
                onTextEdited: { root.installer.loginEdited = true; root.installer.loginName = text; }
            }
            UI.TextField {
                objectName: "installerPassword"
                Layout.fillWidth: true
                label: "Password"
                echoMode: TextInput.Password
                text: root.installer.password
                supportingText: "Also used for sudo. The root account gets its own password next."
                onTextEdited: root.installer.password = text
            }
            UI.TextField {
                objectName: "installerPasswordAgain"
                Layout.fillWidth: true
                label: "Password again"
                echoMode: TextInput.Password
                text: root.installer.passwordAgain
                error: root.installer.passwordAgain.length > 0 && root.installer.passwordAgain !== root.installer.password
                supportingText: error ? "The passwords don't match." : ""
                onTextEdited: root.installer.passwordAgain = text
            }
            UI.TextField {
                objectName: "installerHostname"
                Layout.fillWidth: true
                label: "Computer name"
                text: root.installer.hostname
                maximumCharacters: 63
                error: !root.installer.hostnameValid
                supportingText: error ? "Lower case letters, digits and -." : "How this computer appears on your network."
                onTextEdited: root.installer.hostname = text
            }
        }
    }
}
