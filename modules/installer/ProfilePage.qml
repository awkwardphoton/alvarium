import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../login" as Login

// Your name and photo: shown by the shell (lock screen, Settings, the users
// widget), saved as ~/.face, and optionally given to your account so login
// screens and other apps show them too.
ScrollPage {
    id: root
    property var installer
    readonly property var report: installer.report
    signal choosePhoto()

    icon: "account_circle"
    art: "account"
    title: "You"
    subtitle: "How Alvarium shows you on the lock screen, in Settings and on the desktop."
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Units.dp(12)
        spacing: Units.dp(40)

        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: Units.dp(16)
            Login.UserAvatar {
                id: avatar
                objectName: "installerAvatar"
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Units.dp(176)
                Layout.preferredHeight: Units.dp(176)
                imageSource: root.installer.currentPhoto
                displayName: root.installer.trimmedName || (root.report ? root.report.user.user : "")
                hoverActive: avatarHover.hovered
                activeShape: "very-sunny"
                HoverHandler { id: avatarHover }
                TapHandler { onTapped: root.choosePhoto() }
            }
            UI.Button {
                objectName: "installerChoosePhoto"
                Layout.alignment: Qt.AlignHCenter
                variant: "tonal"
                symbol: "add_a_photo"
                text: root.installer.currentPhoto ? "Change photo" : "Choose a photo"
                onClicked: root.choosePhoto()
            }
            DefaultPhotos { Layout.alignment: Qt.AlignHCenter; installer: root.installer }
            UI.Button {
                Layout.alignment: Qt.AlignHCenter
                visible: root.installer.hasNewPhoto
                variant: "text"
                text: "Keep my current photo"
                onClicked: root.installer.photo = ""
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Units.dp(16)
            UI.TextField {
                objectName: "installerName"
                Layout.fillWidth: true
                label: "Your name"
                text: root.installer.profileName
                maximumCharacters: 64
                error: !root.installer.nameValid
                supportingText: error ? "Names can't contain : , = or \\" : "Shown by Alvarium instead of your login name, " + (root.report ? root.report.user.user : "") + "."
                onTextEdited: root.installer.profileName = text
            }
            OptionRow {
                title: "Use these for my account too"
                description: "Login screens and other apps will show this name and photo. Needs an administrator's password."
                checked: root.installer.profileSystem
                onToggled: on => root.installer.profileSystem = on
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: "Photos are cropped to a centred square. Change them later in Settings › Lock screen."
                typescale: Typography.body.small
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
    }
}
