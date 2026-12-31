import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../.."

Scope {
    id: root
    PersistentProperties {
        id: state
        reloadableId: "alvariumLockState"
        property bool locked: false
        property string wallpaperJson: "{}"
    }
    readonly property var wallpapers: JSON.parse(state.wallpaperJson || "{}")
    property bool lockRequested: false
    property bool suspendRequested: false
    property string pendingResponse: ""
    property bool pendingAvailable: false
    property string status: ""
    signal authenticationFailed()
    property real slideProgress: 0
    property real surfaceOpacity: 1
    property bool unlocking: false
    property bool screensaverActive: false
    // Bound here so the album syncs from shell start rather than the first lock.
    readonly property bool screensaverPhotosReady: ScreensaverPhotos.available
    function activity() {
        screensaverActive = false;
        if (session.secure && state.locked && !unlocking) screensaverTimer.restart();
    }
    // Apps that inhibit idle, such as a playing video, keep the screen unlocked.
    IdleMonitor {
        enabled: LockScreenStyle.autoLockDelay > 0 && !state.locked && !IdleControl.keepAwake
        timeout: Math.max(1, LockScreenStyle.autoLockDelay)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) root.lock()
    }
    Timer {
        id: screensaverTimer
        interval: LockScreenStyle.screensaverDelay
        running: state.locked && session.secure && !root.unlocking
        onTriggered: {
            if (root.busy) restart();
            else root.screensaverActive = true;
        }
    }
    ParallelAnimation {
        id: enterMotion
        SpringAnimation {
            target: root
            property: "slideProgress"
            to: 0
            // Convert the spatial tokens to Qt's spring units for a subtle overshoot.
            spring: Motion.springSlowSpatialStiffness / 150
            damping: Motion.springSlowSpatialDamping / 3.2
            epsilon: 0.0001
        }
        NumberAnimation {
            target: root
            property: "surfaceOpacity"
            to: 1
            duration: Motion.duration(Motion.durationMedium3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }
    ParallelAnimation {
        id: exitMotion
        NumberAnimation {
            target: root
            property: "slideProgress"
            to: 1
            duration: Motion.duration(Motion.durationMedium3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }
        NumberAnimation {
            target: root
            property: "surfaceOpacity"
            to: 0
            // The effects curve settles at the end instead of dropping out.
            duration: Motion.duration(Motion.durationMedium3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingDefaultEffects
        }
        onFinished: {
            state.locked = false;
            root.unlocking = false;
        }
    }
    readonly property bool busy: unlocking || (pam.active && !pam.responseRequired)
    readonly property bool responseVisible: pam.responseVisible

    function lock() {
        if (session.locked || lockRequested) return;
        status = "";
        screensaverActive = false;
        enterMotion.stop();
        exitMotion.stop();
        slideProgress = 1;
        surfaceOpacity = 0;
        unlocking = false;
        lockRequested = true;
        wallpaperQuery.running = true;
        // Picks up photos added to the screensaver folder since the last lock.
        ScreensaverPhotos.refresh();
    }
    function authenticate(response) {
        if (unlocking || !session.secure) return;
        status = "";
        if (pam.active) {
            if (pam.responseRequired) pam.respond(response);
            return;
        }
        pendingResponse = response;
        pendingAvailable = true;
        if (!pam.start()) {
            pendingResponse = "";
            pendingAvailable = false;
            status = "Unable to start authentication. Try again.";
        }
    }
    function suspend() {
        if (session.secure) Quickshell.execDetached(["systemctl", "suspend"]);
        else { root.suspendRequested = true; root.lock(); }
    }
    Connections {
        target: PowerActions
        function onLockRequested() { root.lock(); }
        function onSuspendRequested() { root.suspend(); }
    }
    IpcHandler {
        target: "lockscreen"
        function lock(): void { root.lock(); }
        function suspend(): void { root.suspend(); }
    }
    Process {
        id: wallpaperQuery
        command: ["python3", Quickshell.shellPath("scripts/lock-wallpaper")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { JSON.parse(text); state.wallpaperJson = text; } catch (error) { state.wallpaperJson = "{}"; }
            }
        }
        onExited: {
            if (root.lockRequested) {
                root.lockRequested = false;
                state.locked = true;
            }
        }
    }
    PamContext {
        id: pam
        config: "system-auth"
        onPamMessage: {
            if (responseRequired && root.pendingAvailable) {
                const response = root.pendingResponse;
                root.pendingResponse = "";
                root.pendingAvailable = false;
                respond(response);
            } else if (responseRequired) root.status = message;
        }
        onCompleted: result => {
            root.pendingResponse = "";
            root.pendingAvailable = false;
            if (result === PamResult.Success) {
                root.status = "";
                root.screensaverActive = false;
                root.unlocking = true;
                enterMotion.stop();
                exitMotion.restart();
            } else {
                // The lock content shows its own failure message.
                root.status = "";
                root.authenticationFailed();
            }
        }
    }
    WlSessionLock {
        id: session
        reloadableId: "alvariumSessionLock"
        locked: state.locked
        onSecureChanged: if (secure && !root.unlocking) {
            root.activity();
            enterMotion.restart();
            if (root.suspendRequested) {
                root.suspendRequested = false;
                Quickshell.execDetached(["systemctl", "suspend"]);
            }
        }
        WlSessionLockSurface {
            id: surface
            color: Colors.darkSurface
            LockContent {
                anchors.fill: parent
                wallpaper: root.wallpapers[surface.screen?.name] || ""
                authentication: root
                slideProgress: root.slideProgress
                surfaceOpacity: root.surfaceOpacity
                screenName: surface.screen?.name || ""
            }
        }
    }
}
