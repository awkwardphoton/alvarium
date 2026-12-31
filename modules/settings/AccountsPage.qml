import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI
import "../accounts" as Accounts

// Settings › Accounts: everyone who uses this computer, whether each is a
// grown-up or a child, and adding someone new. Changes go through
// scripts/alvarium-account as root, so the shell's PolkitPrompt asks for an
// administrator's password first.
ColumnLayout {
    id: root
    property alias service: service
    property alias addDialog: addDialog
    readonly property var typeLabels: ({adult: "Grown-up", child: "Child", none: "Not set up yet"})
    // Whether the root-owned helper is installed (scripts/install-alvarium-system).
    property bool installed: true
    spacing: Units.dp(16)

    function suggestedUser(name) {
        return name.toLocaleLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[^a-z0-9]+/g, "").slice(0, 32);
    }
    readonly property string newUser: userField.text.trim()
    readonly property string problem: {
        if (!/^[a-z_][a-z0-9_-]{0,31}$/.test(newUser)) return "A username is lowercase letters and numbers, starting with a letter.";
        if (service.accounts.some(account => account.user === newUser)) return "There's already an account called " + newUser + ".";
        if (passwordField.text.length < 4) return "The password needs at least 4 characters.";
        if (passwordField.text !== confirmField.text) return "The passwords don't match.";
        return "";
    }

    Accounts.AccountService {
        id: service
        onFinished: (ok, message) => { if (ok) addDialog.close(); }
    }
    Process {
        running: root.visible
        command: ["sh", "-c", "test -x /usr/local/libexec/alvarium-account || test -x /usr/local/libexec/strix-account"]
        onExited: code => root.installed = code === 0
    }
    onVisibleChanged: if (visible) service.refresh()

    UI.TypeText {
        Layout.fillWidth: true
        text: "Children's accounts open Kids Space when they log in with the Alvarium session; grown-ups get the full desktop. Changes need an administrator's password."
        typescale: Typography.body.medium
        color: UI.Theme.onSurfaceVariant
        wrapMode: Text.Wrap
    }
    UI.TypeText {
        objectName: "accountsNotInstalled"
        Layout.fillWidth: true
        visible: !root.installed
        text: "Alvarium isn't installed for all accounts yet, so accounts can't be changed here. In a terminal, run: sudo scripts/install-alvarium-system"
        typescale: Typography.body.medium
        color: UI.Theme.error
        wrapMode: Text.Wrap
    }

    SettingsSection {
        Layout.fillWidth: true
        Repeater {
            model: service.accounts
            delegate: SettingsRow {
                id: row
                required property var modelData
                readonly property bool isYou: modelData.user === service.currentUser
                objectName: "account-" + modelData.user
                Layout.fillWidth: true
                title: (modelData.fullName || modelData.user) + (isYou ? " (you)" : "")
                description: modelData.user + " · " + root.typeLabels[modelData.type] + (modelData.admin ? " · Administrator" : "")
                UI.ComboBox {
                    objectName: "accountType-" + row.modelData.user
                    // Your own account isn't changed from here: making it a
                    // child's would take Settings away mid-change.
                    enabled: root.installed && !row.isYou && !service.busy
                    model: row.modelData.type === "none" ? ["Not set up yet", "Grown-up", "Child"] : ["Grown-up", "Child"]
                    currentIndex: row.modelData.type === "none" ? 0 : row.modelData.type === "adult" ? 0 : 1
                    onActivated: index => {
                        const type = currentText === "Grown-up" ? "adult" : currentText === "Child" ? "child" : "";
                        if (type && type !== row.modelData.type) service.setType(row.modelData.user, type);
                    }
                    Accessible.name: "Account type for " + row.title
                }
            }
        }
    }
    UI.TypeText {
        objectName: "accountsError"
        Layout.fillWidth: true
        visible: text.length > 0 && !addDialog.opened
        text: service.error
        typescale: Typography.body.medium
        color: UI.Theme.error
        wrapMode: Text.Wrap
    }
    SettingsButton {
        objectName: "addAccount"
        text: "Add an account"
        enabled: root.installed && !service.busy
        onClicked: {
            nameField.text = "";
            userField.text = "";
            passwordField.text = "";
            confirmField.text = "";
            typeChoice.currentIndex = 1;
            adminCheck.checked = false;
            service.error = "";
            addDialog.open();
        }
    }

    UI.Dialog {
        id: addDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(Units.dp(480), (parent?.width ?? Units.dp(520)) - Units.dp(48))
        symbol: "person_add"
        title: "Add an account"
        supportingText: "They'll log in with this name and password, choosing the Alvarium session."
        acceptText: service.busy ? "Adding…" : "Add"
        acceptEnabled: !service.busy && nameField.text.trim().length > 0 && root.problem === ""
        closeOnAccept: false
        onAccepted: service.create(root.newUser, nameField.text.trim(), typeChoice.currentIndex === 0 ? "adult" : "child",
            typeChoice.currentIndex === 0 && adminCheck.checked, passwordField.text)

        UI.ComboBox {
            id: typeChoice
            objectName: "newAccountType"
            Layout.fillWidth: true
            model: ["A grown-up", "A child (Kids Space)"]
            Accessible.name: "Who the account is for"
        }
        UI.TextField {
            id: nameField
            objectName: "newAccountName"
            Layout.fillWidth: true
            label: "Name"
            leadingIcon: "badge"
            onTextEdited: userField.text = root.suggestedUser(text)
        }
        UI.TextField {
            id: userField
            objectName: "newAccountUser"
            Layout.fillWidth: true
            label: "Username"
            leadingIcon: "alternate_email"
        }
        UI.TextField {
            id: passwordField
            objectName: "newAccountPassword"
            Layout.fillWidth: true
            label: "Password"
            leadingIcon: "password"
            echoMode: TextInput.Password
        }
        UI.TextField {
            id: confirmField
            objectName: "newAccountConfirm"
            Layout.fillWidth: true
            label: "Password again"
            leadingIcon: "password"
            echoMode: TextInput.Password
        }
        UI.Checkbox {
            id: adminCheck
            visible: typeChoice.currentIndex === 0
            Layout.fillWidth: true
            text: "Can administer this computer"
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: service.error || (nameField.text.length && userField.text.length && passwordField.text.length ? root.problem : "")
            typescale: Typography.body.small
            color: UI.Theme.error
            wrapMode: Text.Wrap
        }
    }
}
