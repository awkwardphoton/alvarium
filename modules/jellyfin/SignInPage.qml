import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// Connects to a server, then signs in with Quick Connect or a password.
Item {
    id: root
    required property var api
    property string notice: ""
    property bool choosingServer: !api.serverUrl
    property bool busy: false
    property string error: ""
    property string quickCode: ""
    property string quickSecret: ""
    property bool quickAvailable: false

    function startQuickConnect() {
        quickCode = "";
        quickSecret = "";
        api.quickConnectEnabled(enabled => {
            quickAvailable = enabled;
            if (!enabled) return;
            api.startQuickConnect((error, result) => {
                if (error || !result) { quickAvailable = false; return; }
                quickCode = result.Code;
                quickSecret = result.Secret;
            });
        });
    }
    function connectServer() {
        busy = true;
        error = "";
        api.connect(serverField.text, failure => {
            busy = false;
            if (failure) { error = failure.message; return; }
            choosingServer = false;
        });
    }
    function signIn() {
        busy = true;
        error = "";
        api.signIn(userField.text, passwordField.text, failure => {
            busy = false;
            passwordField.text = "";
            if (failure) error = failure.message;
        });
    }
    onChoosingServerChanged: if (!choosingServer) startQuickConnect()
    Component.onCompleted: if (!choosingServer) startQuickConnect()

    Timer {
        interval: 3000
        repeat: true
        running: root.quickSecret.length > 0 && root.visible && root.api.state === "signedOut"
        onTriggered: root.api.pollQuickConnect(root.quickSecret, (error, authenticated) => {
            if (error && error.status !== 0) root.startQuickConnect();
        })
    }

    Rectangle { anchors.fill: parent; color: UI.Theme.surfaceContainerLow }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - Spacing.space400, Units.dp(440))
        height: content.implicitHeight + Spacing.space400 * 2
        radius: Units.md.sys.shape.corner.extraLarge
        color: UI.Theme.surfaceContainerHigh
        Behavior on height {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping; epsilon: 0.5 }
        }
        clip: true

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Spacing.space400 }
            spacing: Spacing.space250

            RowLayout {
                spacing: Spacing.space150
                Rectangle {
                    width: Units.dp(48); height: width; radius: Units.md.sys.shape.corner.large
                    color: UI.Theme.primaryContainer
                    UI.MaterialIcon { anchors.centerIn: parent; icon: "live_tv"; color: UI.Theme.onPrimaryContainer }
                }
                ColumnLayout {
                    spacing: 0
                    UI.TypeText { text: root.choosingServer ? "Connect to Jellyfin" : "Sign in"; typescale: Typography.headline.small; color: UI.Theme.onSurface }
                    UI.TypeText {
                        visible: !root.choosingServer
                        text: root.api.serverName + " · " + root.api.serverUrl
                        typescale: Typography.body.small
                        color: UI.Theme.onSurfaceVariant
                    }
                }
            }
            UI.TypeText {
                Layout.fillWidth: true
                visible: root.notice.length > 0
                text: root.notice
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.WordWrap
            }

            // Server step.
            UI.TextField {
                id: serverField
                Layout.fillWidth: true
                visible: root.choosingServer
                label: "Server address"
                leadingIcon: "dns"
                text: root.api.serverUrl || "http://localhost:8096"
                supportingText: "For example 192.168.1.20:8096 or https://media.example.com"
                onAccepted: root.connectServer()
            }
            UI.Button {
                Layout.alignment: Qt.AlignRight
                visible: root.choosingServer
                enabled: !root.busy
                text: "Connect"
                variant: "filled"
                onClicked: root.connectServer()
            }

            // Quick Connect.
            ColumnLayout {
                Layout.fillWidth: true
                visible: !root.choosingServer && root.quickCode.length > 0
                spacing: Spacing.space100
                UI.TypeText { text: "Quick Connect"; typescale: Typography.title.small; color: UI.Theme.onSurface }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: "On a device that's already signed in, open Quick Connect in your Jellyfin settings and enter this code."
                    typescale: Typography.body.medium
                    color: UI.Theme.onSurfaceVariant
                    wrapMode: Text.WordWrap
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Units.dp(72)
                    radius: Units.md.sys.shape.corner.large
                    color: UI.Theme.secondaryContainer
                    UI.TypeText {
                        anchors.centerIn: parent
                        text: root.quickCode.split("").join(" ")
                        typescale: Typography.display.small
                        color: UI.Theme.onSecondaryContainer
                    }
                    Accessible.role: Accessible.StaticText
                    Accessible.name: "Quick Connect code " + root.quickCode.split("").join(" ")
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !root.choosingServer && root.quickCode.length > 0
                UI.Divider { Layout.fillWidth: true }
                UI.TypeText { text: "or use a password"; typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                UI.Divider { Layout.fillWidth: true }
            }

            // Password.
            UI.TextField {
                id: userField
                Layout.fillWidth: true
                visible: !root.choosingServer
                label: "Username"
                leadingIcon: "person"
                text: root.api.userName
                onAccepted: passwordField.forceActiveFocus()
            }
            UI.TextField {
                id: passwordField
                Layout.fillWidth: true
                visible: !root.choosingServer
                label: "Password"
                leadingIcon: "password"
                echoMode: TextInput.Password
                onAccepted: root.signIn()
            }
            UI.TypeText {
                Layout.fillWidth: true
                visible: root.error.length > 0
                text: root.error
                typescale: Typography.body.medium
                color: UI.Theme.error
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.fillWidth: true
                visible: !root.choosingServer
                UI.Button { text: "Change server"; variant: "text"; onClicked: { root.error = ""; root.choosingServer = true; } }
                Item { Layout.fillWidth: true }
                UI.LoadingIndicator { visible: root.busy; running: visible; size: Units.dp(24) }
                UI.Button { text: "Sign in"; variant: "filled"; enabled: !root.busy && userField.text.length > 0; onClicked: root.signIn() }
            }
        }
    }
}
