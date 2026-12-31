import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI
import "../bar" as Bar

// The people with accounts on this computer, you first. Switch locks this
// session and opens the login screen; so does someone else's face. Plus adds
// an account in a terminal, and the cog opens your settings.
Rectangle {
    id: root
    property int columns: 2
    property int rows: 2
    // Stands in for the accounts, and the commands only report, for tests.
    property var sample: null
    property bool dryRun: false
    property string lastCommand: ""
    property var accounts: []
    readonly property string me: Quickshell.env("USER") ?? ""
    readonly property var users: {
        const list = (sample ?? accounts).slice();
        return list.sort((a, b) => (b.name === me) - (a.name === me) || a.fullName.localeCompare(b.fullName));
    }
    readonly property string scripts: decodeURIComponent(Qt.resolvedUrl("../../scripts").toString().replace(/^file:\/\//, ""))
    function run(command) {
        lastCommand = command.join(" ");
        if (!dryRun) Quickshell.execDetached(command);
    }
    function switchUser() { run([scripts + "/switch-user"]); }
    function addUser() { run(["kitty", "--title", "Add a user", scripts + "/add-user"]); }
    function openSettings() { run(["quickshell", "ipc", "-p", decodeURIComponent(Qt.resolvedUrl("../../shell.qml").toString().replace(/^file:\/\//, "")), "call", "settings", "openPage", "user"]); }
    // Accounts people sign in to: regular user ids and a real shell.
    function parse(text) {
        const found = [];
        for (const line of text.split("\n")) {
            const [name, , uid, , gecos, home, shell] = line.split(":");
            if (!name || Number(uid) < 1000 || Number(uid) >= 60000 || /(nologin|false)$/.test(shell ?? "")) continue;
            const fullName = (gecos ?? "").split(",")[0] || name;
            const avatar = name === me && LockScreenStyle.userImage ? LockScreenStyle.userImage : "/var/lib/AccountsService/icons/" + name;
            found.push({name: name, fullName: fullName, avatar: avatar});
        }
        return found;
    }
    radius: DesktopStyle.cardRadius
    color: Qt.rgba(UI.Theme.surfaceContainerLowest.r, UI.Theme.surfaceContainerLowest.g, UI.Theme.surfaceContainerLowest.b, 0.92)
    Accessible.role: Accessible.Grouping
    Accessible.name: "Users"

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }

    Process {
        running: root.sample === null
        command: ["getent", "passwd"]
        stdout: StdioCollector { onStreamFinished: root.accounts = root.parse(text) }
    }

    ColumnLayout {
        anchors { fill: parent; margins: Spacing.space200 }
        spacing: Units.dp(8)
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Units.dp(4)
            spacing: Units.dp(6)
            UI.MaterialIcon { icon: "group"; iconSize: Units.dp(18); color: UI.Theme.primary }
            UI.TypeText { Layout.fillWidth: true; text: "Users"; typescale: Typography.title.small; color: UI.Theme.primary; elide: Text.ElideRight }
            TimerPill {
                objectName: "userSettings"
                Layout.preferredWidth: Units.dp(48)
                Layout.preferredHeight: Units.dp(32)
                symbol: "settings"
                iconSize: Units.dp(20)
                name: "User settings"
                onClicked: root.openSettings()
            }
        }
        RowLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Units.dp(12)
            // As many faces as fit beside the buttons, you first.
            Item {
                id: faces
                Layout.fillWidth: true
                Layout.fillHeight: true
                readonly property real faceSize: Math.max(Units.dp(32), Math.min(height - Units.dp(30), width, Units.dp(96)))
                readonly property int fit: Math.max(1, Math.floor((width + Units.dp(8)) / (faceSize + Units.dp(8))))
                Row {
                    anchors.centerIn: parent
                    spacing: Units.dp(8)
                    Repeater {
                        model: root.users.slice(0, faces.fit)
                        delegate: UserFace {
                            required property var modelData
                            objectName: "userFace"
                            user: modelData
                            current: modelData.name === root.me
                            faceSize: faces.faceSize
                            onClicked: root.switchUser()
                        }
                    }
                }
            }
            ColumnLayout {
                // From the card, not the row, so the row lays out once.
                Layout.preferredWidth: Math.min((root.width - Units.dp(36)) * 0.48, Units.dp(140))
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: Units.dp(8)
                TimerPill {
                    objectName: "switchUser"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    accent: true
                    symbol: "switch_account"
                    name: "Switch user"
                    onClicked: root.switchUser()
                }
                TimerPill {
                    objectName: "addUser"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    symbol: "add"
                    name: "Add a user"
                    onClicked: root.addUser()
                }
            }
        }
    }
}
