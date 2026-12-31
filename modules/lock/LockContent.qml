import QtQuick
import Quickshell
import Quickshell.Io
import "../bar"
import "../login" as Login
import "../login/styles" as LoginStyles
import "../.."

// The lock screen is the shared login scene with one account, the shell's live
// colors and the shell's own overlays: top bar, media controls and screensaver.
FocusScope {
    id: root
    property string wallpaper: ""
    property string screenName: ""
    property string userName: LockScreenStyle.userName || Quickshell.env("USER") || "User"
    property var authentication: null
    property bool preview: false
    property bool previewScreensaverActive: false
    readonly property bool screensaverActive: root.authentication?.screensaverActive ?? previewScreensaverActive
    readonly property bool showPassword: scene.revealed
    focus: true
    function activity() {
        if (root.authentication) root.authentication.activity();
        else if (root.preview) {
            previewScreensaverActive = false;
            previewIdle.restart();
        }
    }
    Timer {
        id: previewIdle
        interval: LockScreenStyle.screensaverDelay
        running: root.preview && !root.previewClosing
        onTriggered: root.previewScreensaverActive = true
    }
    onScreensaverActiveChanged: {
        if (screensaverActive) { scene.dismiss(); screensaver.forceActiveFocus(); }
        else scene.forceActiveFocus();
    }

    // The scene's tokens follow the shell (QML singletons are per engine, so SDDM is unaffected).
    Binding { target: LoginStyles.Theme; property: "schemeOverride"; value: Colors.scheme }
    Binding { target: LoginStyles.Theme; property: "mode"; value: ColorSettings.mode }
    Binding { target: LoginStyles.Units; property: "scale"; value: Units.scale }
    Binding { target: LoginStyles.Units; property: "fontScale"; value: Units.fontScale }

    ListModel { id: account }
    Component.onCompleted: {
        account.append({name: Quickshell.env("USER") || "user", realName: root.userName,
            icon: LockScreenStyle.userImage ? String(WindowIconOverrides.iconSource(LockScreenStyle.userImage)) : ""});
        if (preview) previewEnter.restart();
    }
    // Adapts PAM in LockScreen to the scene's SDDM-style backend.
    QtObject {
        id: lockBackend
        readonly property bool canReboot: false
        readonly property bool canPowerOff: false
        signal loginFailed()
        signal loginSucceeded()
        function login(user, password, session) {
            if (root.preview) { root.closePreview(); return; }
            if (root.authentication) root.authentication.authenticate(password);
        }
    }
    Connections {
        target: root.authentication
        ignoreUnknownSignals: true
        function onAuthenticationFailed() { lockBackend.loginFailed(); }
        function onUnlockingChanged() { if (root.authentication.unlocking) lockBackend.loginSucceeded(); }
        // PAM prompts such as a second factor re-enable the field with their message.
        function onStatusChanged() {
            if (!root.authentication.status) return;
            scene.busy = false;
            scene.message = root.authentication.status;
        }
    }

    HoverHandler {
        property point previousPosition: Qt.point(-1, -1)
        onPointChanged: {
            if (!hovered) return;
            const position = point.position;
            const previous = previousPosition;
            previousPosition = position;
            if (previous.x >= 0 && (Math.abs(position.x - previous.x) > 1 || Math.abs(position.y - previous.y) > 1)) root.activity();
        }
    }
    LockScreensaver {
        id: screensaver
        anchors.fill: parent
        z: 100
        active: root.screensaverActive
        onActivity: root.activity()
        Keys.onPressed: event => { root.activity(); event.accepted = true; }
    }

    property bool screenshotPending: false
    readonly property string screenshotScript: decodeURIComponent(Qt.resolvedUrl("../../scripts/screenshot").toString().replace(/^file:\/\//, ""))
    function takeScreenshot() {
        if (screenshotPending) return;
        screenshotPending = true;
        screenshotPath.running = true;
    }
    Shortcut { sequence: "Print"; onActivated: { root.activity(); root.takeScreenshot(); } }
    Shortcut { sequence: "Escape"; enabled: root.preview && !scene.revealed; onActivated: root.closePreview() }
    Process {
        id: screenshotPath
        command: [root.screenshotScript, "--prepare"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (!path) { root.screenshotPending = false; return; }
                const started = root.grabToImage(result => {
                    if (result.saveToFile(path))
                        Quickshell.execDetached([root.screenshotScript, "--image", path]);
                    else console.warn("Could not save lockscreen screenshot", path);
                    root.screenshotPending = false;
                });
                if (!started) root.screenshotPending = false;
            }
        }
    }

    QtObject {
        id: clockEntrance
        property real progress: root.slideProgress <= 0.5 ? 1 : 0
        Behavior on progress {
            enabled: !Motion.reducedMotion
            SpringAnimation {
                spring: Motion.qtSpring(Motion.springSlowSpatialStiffness)
                damping: Motion.springSlowSpatialDamping / 3
                epsilon: 0.0001
            }
        }
    }
    property real slideProgress: previewProgress
    property real previewProgress: 1
    property real previewOpacity: 0
    property bool previewClosing: false
    property real surfaceOpacity: previewOpacity
    function closePreview() {
        if (!preview || previewClosing) return;
        previewClosing = true;
        previewEnter.stop();
        previewExit.restart();
    }
    ParallelAnimation {
        id: previewEnter
        SpringAnimation {
            target: root
            property: "previewProgress"
            to: 0
            // Convert the spatial tokens to Qt's spring units for a subtle overshoot.
            spring: Motion.springSlowSpatialStiffness / 150
            damping: Motion.springSlowSpatialDamping / 3.2
            epsilon: 0.0001
        }
        NumberAnimation {
            target: root
            property: "previewOpacity"
            to: 1
            duration: Motion.duration(Motion.durationMedium3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingStandard
        }
    }
    ParallelAnimation {
        id: previewExit
        NumberAnimation {
            target: root
            property: "previewProgress"
            to: 1
            duration: Motion.duration(Motion.durationMedium3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }
        NumberAnimation {
            target: root
            property: "previewOpacity"
            to: 0
            // The effects curve settles at the end instead of dropping out.
            duration: Motion.duration(Motion.durationMedium3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingDefaultEffects
        }
        onFinished: Qt.quit()
    }

    LockBarHost {
        opacity: 1 - screensaver.opacity
        z: 10
        anchors.top: parent.top
        width: parent.width
        height: Units.topBarHeight
        screenName: root.screenName
        preview: root.preview
    }
    Item {
        anchors.fill: parent
        enabled: !root.screensaverActive
        opacity: root.surfaceOpacity * (1 - screensaver.opacity)
        // Shared-axis motion, like workspace switches: a fifth of the height while fading.
        transform: Translate { y: -root.height * 0.2 * root.slideProgress }
        Login.LoginScene {
            id: scene
            objectName: "lockScene"
            anchors.fill: parent
            focus: true
            backend: lockBackend
            users: account
            wallpaper: root.wallpaper
            clockScale: LockScreenStyle.clockScale
            clockStyle: LockScreenStyle.clockFont
            entranceProgress: clockEntrance.progress
            idleHint: "Press any key to unlock"
            idleHintSymbol: "lock"
            avatarShape: LockScreenStyle.userImageShape
            avatarSpinPeriod: LockScreenStyle.userImageRotationDuration
            passwordShapes: LockScreenStyle.passwordShapes
            authenticationPrompt: "Enter password"
            responseVisible: root.authentication?.responseVisible ?? false
            onActivity: root.activity()
        }
        NowPlayingTile {
            id: lockMediaControls
            lyricsButton: false
            z: 2
            width: Math.min(Units.dp(400), root.width - Units.dp(48))
            height: implicitHeight
            anchors.right: parent.right
            anchors.rightMargin: Units.dp(13)
            y: Units.dp(36)
            keyboardControls: false
            // Locked media controls must never activate an application behind the lock.
            activateAction: () => {}
            opacity: root.mediaAvailable && !root.showPassword ? 1 : 0
            scale: opacity > 0 ? 1 : 0.96
            transformOrigin: Item.Top
            visible: opacity > 0
            enabled: root.mediaAvailable && !root.showPassword
            Behavior on opacity {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: lockMediaControls.enabled ? Motion.easingStandardDecelerate : Motion.easingStandardAccelerate }
            }
            Behavior on scale {
                enabled: !Motion.reducedMotion
                NumberAnimation { duration: Motion.duration(Motion.durationMedium4); easing.type: Easing.BezierSpline; easing.bezierCurve: lockMediaControls.enabled ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate }
            }
            MouseArea { anchors.fill: parent; z: -1 }
            SurfaceElevation {
                anchors.fill: parent
                z: -2
                radius: lockMediaControls.radius
                level: ElevationStyle.quickSettingsLevel
            }
        }
    }

    property bool mediaWasPlaying: false
    readonly property bool mediaAvailable: NowPlaying.available && (NowPlaying.player?.isPlaying || mediaWasPlaying)
    Connections {
        target: NowPlaying.player
        function onIsPlayingChanged() { if (NowPlaying.player?.isPlaying) root.mediaWasPlaying = true; }
    }
    Connections {
        target: NowPlaying
        function onAvailableChanged() { if (!NowPlaying.available) root.mediaWasPlaying = false; }
    }
    onMediaAvailableChanged: if (mediaAvailable) mediaWasPlaying = true
}
