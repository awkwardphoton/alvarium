import QtQuick
import Quickshell
import "modules/installer"

// Captures each installer step in system mode (dry run) at a few sizes, for
// checking the design: scripts/tests/run-installer-capture DIR.
ShellRoot {
    id: shell
    Installer { id: installer }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    readonly property string capture: Quickshell.env("INSTALLER_CAPTURE")
    readonly property var sizes: [[1600, 900], [1280, 800]]
    property int sizeIndex: 0
    property int stepIndex: 0
    property int shot: 0
    function shoot() {
        const size = sizes[sizeIndex];
        const mine = ++shot;
        // A grab now and then never calls back (the compositor skipped a
        // frame); the watchdog tries again.
        watchdog.restart();
        find(installer.window.contentItem, "installerStage").grabToImage(result => {
            if (mine !== shot) return;
            watchdog.stop();
            result.saveToFile(capture + "/" + size[0] + "x" + size[1] + "-" + String(stepIndex).padStart(2, "0") + "-" + installer.stepId + ".png");
            advance();
        });
    }
    Timer { id: watchdog; interval: 5000; onTriggered: { console.warn("capture: grab timed out, retrying"); shell.shoot(); } }
    function advance() {
        stepIndex += 1;
        if (stepIndex >= installer.steps.length) {
            stepIndex = 0;
            sizeIndex += 1;
            if (sizeIndex >= sizes.length) { console.log("CAPTURE_DONE"); Qt.quit(); return; }
        }
        start();
    }
    function start() {
        installer.window.width = sizes[sizeIndex][0];
        installer.window.height = sizes[sizeIndex][1];
        installer.go(stepIndex);
        timer.restart();
    }
    Timer { id: timer; interval: 1800; onTriggered: shell.shoot() }
    Timer {
        running: true; interval: 500; repeat: true
        onTriggered: if (installer.report) { running = false; installer.setFullName("Ada Lovelace"); const usable = installer.report.disks.filter(d => d.bigEnough); if (usable.length) installer.disk = usable[usable.length - 1].path; installer.photo = Qt.resolvedUrl("assets/avatars/owl.png"); shell.start(); }
    }
}
