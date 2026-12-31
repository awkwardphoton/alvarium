pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screen sleep for the session. Alvarium runs no idle daemon: the shell turns the
// displays off (Hyprland DPMS) after `screenOffDelay` seconds without input, and
// LockScreen locks after LockScreenStyle.autoLockDelay. Keep awake suspends
// both until it is turned off again by disabling those idle monitors, not with
// an idle inhibitor: Hyprland ignores inhibitors on layer surfaces like the bar.
Scope {
    id: root
    // Seconds without input before the screen turns off; 0 never turns it off.
    property int screenOffDelay: 600
    // Not saved: keep awake lasts until it is turned off, the shell reloads or
    // the session ends.
    property bool keepAwake: false
    readonly property bool screenOff: monitor.enabled && monitor.isIdle
    signal feedback(string text)

    function setKeepAwake(on) {
        if (keepAwake === on) return;
        keepAwake = on;
        SystemSounds.toggled(on);
        feedback(on ? "Keep awake on. The screen will stay on and unlocked."
            : "Keep awake off. The screen sleeps when idle.");
    }
    function toggleKeepAwake() { setKeepAwake(!keepAwake); }

    // Apps that inhibit idle, such as a playing video, keep the screen on.
    IdleMonitor {
        id: monitor
        enabled: root.screenOffDelay > 0 && !root.keepAwake
        timeout: Math.max(1, root.screenOffDelay)
        respectInhibitors: true
    }
    onScreenOffChanged: Quickshell.execDetached(["hyprctl", "dispatch",
        "hl.dsp.dpms({action=\"" + (screenOff ? "off" : "on") + "\"})"])

    IpcHandler {
        target: "idle"
        function toggleKeepAwake(): void { root.toggleKeepAwake(); }
        function setKeepAwake(on: bool): void { root.setKeepAwake(on); }
        function keepAwakeOn(): bool { return root.keepAwake; }
        function screenOffDelay(): int { return root.screenOffDelay; }
    }
}
