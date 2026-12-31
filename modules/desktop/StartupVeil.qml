import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI
import "../../components/universal" as Universal

// The loading veil shown over the desktop while the shell starts after login,
// like the field Pixel phones show while the launcher loads after boot. It
// appears once per Hyprland session, not on shell reloads, stays for at least
// minimumDuration and until the shell is ready, then dissolves. It takes no
// input, so a stalled start never traps the user.
Scope {
    id: root
    property bool active: false
    property bool minimumElapsed: false
    readonly property int minimumDuration: Motion.durationExtraLong4 * 2
    // Gives up waiting on readiness, so the veil can never stay up for good.
    readonly property int maximumDuration: Motion.durationExtraLong4 * 12
    readonly property bool shellReady: Colors.ready

    function start(): void {
        minimumElapsed = false;
        active = true;
        minimumTimer.restart();
        maximumTimer.restart();
    }
    function finish(): void {
        if (active && minimumElapsed && shellReady) active = false;
    }
    onMinimumElapsedChanged: finish()
    onShellReadyChanged: finish()

    Timer { id: minimumTimer; interval: root.minimumDuration; onTriggered: root.minimumElapsed = true }
    Timer { id: maximumTimer; interval: root.maximumDuration; onTriggered: root.active = false }

    // The marker records the Hyprland instance that has already seen the
    // veil; a reload finds its own signature there and skips it.
    Process {
        running: true
        command: ["sh", "-c",
            'if [ "$(cat "$1" 2>/dev/null)" = "$2" ]; then echo seen; else printf %s "$2" > "$1"; echo first; fi',
            "sh",
            (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/alvarium-startup-veil",
            Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "session"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "first") root.start()
        }
    }

    IpcHandler {
        target: "startup-veil"
        // Replays the startup veil, for previewing it without logging in again.
        function replay(): void { root.start(); }
    }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: window
            required property var modelData
            screen: modelData
            // Stays mapped until the dissolve has finished.
            visible: root.active || veil.intensity > 0
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "alvarium-startup-veil"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            Universal.AuraField {
                id: veil
                anchors.fill: parent
                shown: root.active
            }
            UI.Reveal {
                anchors.centerIn: parent
                width: indicator.width
                height: indicator.height
                shown: root.active
                speed: "slow"
                UI.LoadingIndicator { id: indicator; size: Units.dp(64) }
            }
        }
    }
}
