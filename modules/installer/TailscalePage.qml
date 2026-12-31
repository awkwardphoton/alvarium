pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../.."
import "../../components" as UI

// The Alvarium ISO's Tailscale step: sign this computer in to your tailnet, with
// a link and QR code to open on your phone. The installer moves the signed-in
// node to the new system, so it boots already on your tailnet, reachable with
// Tailscale SSH and closed to everything else.
ScrollPage {
    id: root
    property var installer
    // idle, starting, waiting (a login link is shown), done, failed
    property string phase: "idle"
    property string authUrl: ""
    property string qr: ""
    property string error: ""
    property var status: null
    readonly property bool signedIn: !!status && status.BackendState === "Running"
    readonly property string tailnet: status && status.CurrentTailnet ? status.CurrentTailnet.Name : ""
    readonly property string account: {
        if (!status || !status.Self || !status.User) return "";
        const user = status.User[String(status.Self.UserID)];
        return user ? user.LoginName : "";
    }
    readonly property string nodeName: status && status.Self ? status.Self.DNSName.replace(/\.$/, "") : ""

    onSignedInChanged: { installer.tailscaleSignedIn = signedIn; if (signedIn) phase = "done"; }
    onVisibleChanged: if (visible) checker.running = true

    function signIn() {
        error = "";
        authUrl = "";
        qr = "";
        phase = "starting";
        upper.buffer = "";
        upper.depth = 0;
        upper.running = true;
    }
    function receive(event) {
        if (event.AuthURL) { authUrl = event.AuthURL; phase = "waiting"; }
        if (event.QR) qr = event.QR;
        if (event.Error) error = event.Error;
        if (event.BackendState === "Running") checker.running = true;
    }

    // `tailscale up --json` prints JSON objects, possibly over several lines.
    Process {
        id: upper
        property string buffer: ""
        property int depth: 0
        command: ["sh", "-c", "systemctl start tailscaled.service && exec tailscale up --json --qr --ssh --timeout=0 --hostname=\"$1\"",
            "sh", root.installer.hostname]
        stdout: SplitParser {
            onRead: line => {
                upper.buffer += line + "\n";
                upper.depth += (line.match(/{/g) || []).length - (line.match(/}/g) || []).length;
                if (upper.depth > 0) return;
                const text = upper.buffer.trim();
                upper.buffer = "";
                upper.depth = 0;
                if (!text) return;
                try { root.receive(JSON.parse(text)); } catch (problem) { console.warn("tailscale up:", text); }
            }
        }
        stderr: SplitParser { onRead: line => { if (line.trim()) root.error = line.trim(); } }
        onExited: code => {
            if (code === 0) { checker.running = true; return; }
            if (!root.signedIn) { root.phase = "failed"; if (!root.error) root.error = "tailscale up stopped (exit " + code + ")."; }
        }
    }
    Process {
        id: checker
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.status = JSON.parse(text); } catch (problem) { root.status = null; }
            }
        }
    }
    Process {
        id: logout
        command: ["tailscale", "logout"]
        onExited: { root.status = null; root.phase = "idle"; checker.running = true; }
    }
    // While waiting for the phone, check now and then; `up` usually reports first.
    Timer {
        interval: 3000
        repeat: true
        running: root.visible && root.phase === "waiting"
        onTriggered: checker.running = true
    }

    icon: "vpn_lock"
    art: "tailscale"
    title: "Tailscale"
    subtitle: "Alvarium reaches this computer over your tailnet, never from the internet: the firewall lets in only Tailscale, plus casting and KDE Connect on your own network. Sign in now and the new system starts on your tailnet, with Tailscale SSH."

    UI.Card {
        Layout.fillWidth: true
        visible: root.signedIn
        color: UI.Theme.primaryContainer
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon { icon: "verified_user"; color: UI.Theme.onPrimaryContainer }
            UI.TypeText {
                Layout.fillWidth: true
                text: "Signed in" + (root.account ? " as " + root.account : "") + (root.tailnet && root.tailnet !== root.account ? " on " + root.tailnet : "") + "."
                    + (root.nodeName ? " This computer will be " + root.nodeName + "." : "")
                typescale: Typography.body.large
                color: UI.Theme.onPrimaryContainer
                wrapMode: Text.Wrap
            }
        }
        UI.Button {
            variant: "text"
            text: "Use another account"
            onClicked: logout.running = true
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: !root.signedIn
        spacing: Units.dp(16)
        UI.Button {
            objectName: "installerTailscaleSignIn"
            visible: root.phase === "idle" || root.phase === "failed"
            variant: "filled"
            symbol: "login"
            text: "Sign in to Tailscale"
            enabled: root.installer.hostnameValid
            onClicked: root.signIn()
        }
        RowLayout {
            visible: root.phase === "starting"
            spacing: Units.dp(12)
            UI.LoadingIndicator { size: Units.dp(32) }
            UI.TypeText { text: "Starting Tailscale…"; typescale: Typography.body.large }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.phase === "waiting"
            spacing: Units.dp(32)
            Rectangle {
                Layout.preferredWidth: Units.dp(200)
                Layout.preferredHeight: Units.dp(200)
                radius: Units.dp(16)
                color: "white"
                visible: root.qr.length > 0
                Image {
                    anchors.fill: parent
                    anchors.margins: Units.dp(12)
                    source: root.qr
                    smooth: false
                    fillMode: Image.PreserveAspectFit
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Units.dp(8)
                UI.TypeText {
                    Layout.fillWidth: true
                    text: "Scan the code with your phone, or open this link on any device, and sign in:"
                    typescale: Typography.body.large
                    wrapMode: Text.Wrap
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: root.authUrl
                    typescale: Typography.title.medium
                    color: UI.Theme.primary
                    wrapMode: Text.WrapAnywhere
                }
                RowLayout {
                    spacing: Units.dp(12)
                    UI.LoadingIndicator { size: Units.dp(24) }
                    UI.TypeText { text: "Waiting for you to sign in…"; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
                }
            }
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.error.length > 0 && root.phase === "failed"
            text: root.error
            typescale: Typography.body.large
            color: UI.Theme.error
            wrapMode: Text.Wrap
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: "You can skip this: Tailscale is installed and running either way, and `sudo tailscale up --ssh` signs in later."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
    }
}
