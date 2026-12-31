import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import Quickshell.Io
import "modules/settings" as Settings

// Settings > Display against a fake helper (scripts/tests/fixtures/fake-display):
// choosing 4K keeps things the same size, a change goes back by itself when it
// is not kept, and only a kept change is saved. Never touches the real screen.
ShellRoot {
    id: shell
    readonly property string log: Quickshell.env("XDG_RUNTIME_DIR") + "/fake-display.log"
    ApplicationWindow {
        visible: true
        width: 900; height: 900
        Settings.DisplayMonitors {
            id: displays
            width: parent.width
            confirmSeconds: 2
            helper: decodeURIComponent(Qt.resolvedUrl("scripts/tests/fixtures/fake-display").toString().replace(/^file:\/\//, ""))
            active: true
        }
    }
    FileView { id: logFile; path: shell.log; blockLoading: true }
    function calls() { logFile.reload(); return logFile.text().trim().split("\n").filter(line => line); }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        function check() {
            tryVerify(() => displays.monitors.length === 1, 5000, "lists the monitor");
            const card = find(displays, "displayMonitorCard");
            compare(card.currentWidth, 1920);
            compare(card.scales.indexOf(2) >= 0, true);
            compare(card.recommended, 1, "1080p on a TV is fine at 100%");

            // 4K from 1080p at 100%: everything stays the same size, at 200%.
            card.chooseResolution(card.resolutions.findIndex(item => item.width === 3840));
            tryVerify(() => displays.confirming, 5000, "asks to keep it");
            compare(displays.monitors[0].mode, "3840x2160@60.00");
            compare(displays.monitors[0].scale, 2);
            verify(find(displays, "displayMonitorCard").busy, "card waits while asking");

            // Not kept: it goes back by itself and nothing is saved.
            tryVerify(() => !displays.confirming && displays.busyName === "" && displays.monitors[0].scale === 1, 6000, "reverts");
            compare(displays.monitors[0].mode, "1920x1080@60.00");
            verify(!shell.calls().some(line => line.startsWith("save")), "a change nobody kept is not saved");

            // Kept: saved once.
            displays.change({name: "HDMI-A-1", mode: "3840x2160@60.00", scale: 2, transform: 0}, true);
            tryVerify(() => displays.confirming, 5000);
            displays.keep();
            tryVerify(() => shell.calls().filter(line => line.startsWith("save")).length === 1, 5000, "keeping saves");
            wait(2500);
            compare(displays.monitors[0].scale, 2, "a kept change stays");
            compare(displays.error, "");
            console.log("DISPLAY_SETTINGS_PASS");
            Qt.quit();
        }
    }
    Timer { running: true; interval: 300; onTriggered: { try { test.check(); } catch (error) { console.log("DISPLAY_SETTINGS_FAIL " + error); Qt.quit(); } } }
}
