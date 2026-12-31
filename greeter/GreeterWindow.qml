import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/login" as Login
import "../modules/login/styles"

FloatingWindow {
    id: window
    property bool preview: false
    property var sessionData: []
    property string metadataError: ""
    visible: true
    title: preview ? "Alvarium greeter preview" : "Alvarium Login"
    implicitWidth: Units.dp(1280)
    implicitHeight: Units.dp(800)
    color: Theme.surface
    ListModel { id: accounts; property int lastIndex: 0 }
    ListModel { id: desktops; property int lastIndex: 0 }
    Process {
        id: metadata
        running: true
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("data.py").toString().replace(/^file:\/\//,""))]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    accounts.clear(); desktops.clear();
                    for (const user of data.users) accounts.append(user);
                    window.sessionData = data.sessions;
                    for (const session of data.sessions) desktops.append({name: session.name});
                    if (!data.users.length) window.metadataError = "No login accounts were found.";
                    else if (!data.sessions.length) window.metadataError = "No Wayland desktop sessions were found.";
                    scene.message = window.metadataError;
                } catch (_) { scene.message = "Could not load login accounts and sessions."; }
            }
        }
        onExited: code => { if (code !== 0) scene.message = "Could not load login accounts and sessions."; }
    }
    FileView {
        path: decodeURIComponent(Qt.resolvedUrl("../greeter-config.json").toString().replace(/^file:\/\//,""))
        onLoaded: {
            try {
                const data=JSON.parse(text());
                scene.wallpaper=data.wallpaper ? Qt.resolvedUrl("../"+data.wallpaper) : "";
            } catch (_) { console.warn("Invalid greeter appearance configuration"); }
        }
    }
    // Written by alvarium-boot-handoff when Plymouth hands off to the greeter.
    FileView { id: bootHandoff; path: "/run/alvarium-boot-handoff"; blockLoading: true; printErrors: false }
    AuthController {
        id: authentication
        command: window.sessionData[scene.sessionIndex]?.command || []
        environment: window.sessionData[scene.sessionIndex]?.environment || []
        onStarted: { scene.busy = true; scene.responseVisible = false; }
        onPrompt: (message, echo) => {
            scene.authenticationPrompt = /password/i.test(message) ? "Enter password" : message;
            scene.responseVisible = echo; scene.busy = false; Qt.callLater(() => scene.focusPassword());
        }
        onInformation: (message, error) => { if (error) scene.showError(message); else scene.message = message; }
        onFailed: (message, retryable) => {
            scene.busy = false; scene.showError(message);
            if (retryable && scene.loginName) retry.restart();
        }
        onLaunchRequested: { scene.busy = true; scene.message = "Signing in…"; }
    }
    Timer {
        id: retry
        interval: Motion.durationShort4
        onTriggered: if (!window.preview && scene.loginName) authentication.begin(scene.loginName)
    }
    QtObject {
        id: loginBackend
        readonly property bool canReboot: true
        readonly property bool canPowerOff: true
        signal loginFailed()
        signal loginSucceeded()
        function login(user, response, session) {
            if (window.preview) { previewFailure.restart(); return; }
            if (authentication.awaitingResponse) authentication.respond(response);
            else { scene.busy = false; scene.message = "Waiting for the login service. Please try again."; }
        }
        function reboot() { if (window.preview) scene.message="Preview: restart requested"; else { power.command=["systemctl","reboot"];power.running=true; } }
        function powerOff() { if (window.preview) scene.message="Preview: shutdown requested"; else { power.command=["systemctl","poweroff"];power.running=true; } }
    }
    Process { id: power; onExited: code => { if(code!==0)scene.message="The power action could not be completed."; } }
    Timer { id: previewFailure; interval: Motion.durationExtraLong1; onTriggered: loginBackend.loginFailed() }
    Login.LoginScene {
        id: scene
        anchors.fill: parent
        backend: loginBackend
        users: accounts
        sessions: desktops
        cancelWhileBusy: !authentication.launching
        wallpaper: ""
        revealed: true
        // Previews play it on request: ALVARIUM_BOOT_INTRO=1 scripts/greeter-preview
        bootIntro: {
            if (window.preview) return Quickshell.env("ALVARIUM_BOOT_INTRO") === "1";
            const stamp = Number(bootHandoff.text());
            return stamp > 0 && Math.abs(Date.now() / 1000 - stamp) < 20;
        }
        onAccountSelected: account => {
            retry.stop();
            if (!window.preview) authentication.begin(account);
        }
        onCancelRequested: { retry.stop(); if (!window.preview) authentication.cancel(); }
    }
    IpcHandler {
        target: "alvarium-greeter"
        function capture(path: string): void { scene.grabToImage(result => result.saveToFile(path)); }
        function selectUser(account: string): void {
            if (!window.preview) return;
            for(let i=0;i<accounts.count;i++) {
                const user=accounts.get(i);
                if(user.name===account) { scene.selectUser(user.name,user.realName,user.icon); return; }
            }
        }
        function back(): void { if(window.preview)scene.backToUsers(); }
        function closePreview(): void { if(window.preview)Qt.quit(); }
    }
}
