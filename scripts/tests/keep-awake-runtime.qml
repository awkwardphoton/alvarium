import QtQuick
import QtTest
import Quickshell
import "modules/bar" as Bar

// Keep awake: the service toggles and says so, the Quick Settings tile and the
// top bar indicator follow it, and the indicator turns it off. Never changes
// the real screen: the 10-minute screen-off timer cannot fire during the test.
// Needs the Wayland session for the Quick Settings panel.
ShellRoot {
    id: shell
    Bar.QuickSettingsPanel { id: panel; persistTileOrder: false }
    PanelWindow {
        anchors.top: true
        implicitWidth: 120; implicitHeight: 48
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        Bar.KeepAwakeIndicator { id: indicator; anchors.centerIn: parent }
    }
    property var said: []
    Connections { target: IdleControl; function onFeedback(text) { shell.said = shell.said.concat([text]); } }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        function check() {
            compare(IdleControl.keepAwake, false, "starts off");
            verify(IdleControl.screenOffDelay > 0, "has a screen-off delay");
            compare(indicator.implicitWidth, 0, "no indicator while off");

            IdleControl.toggleKeepAwake();
            compare(IdleControl.keepAwake, true);
            compare(shell.said.length, 1, "toggling says so");
            verify(shell.said[0].indexOf("on") > 0);
            compare(IdleControl.screenOff, false, "screen-off monitor paused");
            tryVerify(() => indicator.implicitWidth > 0 && find(indicator, "keepAwakeIcon").parent.opacity === 1, 3000, "indicator reveals");

            // Setting the same state is quiet.
            IdleControl.setKeepAwake(true);
            compare(shell.said.length, 1);

            panel.open();
            tryVerify(() => find(panel.contentItem, "quickSettingsTile-awake") !== null, 3000, "Keep awake tile exists");
            const tile = find(panel.contentItem, "quickSettingsTile-awake");
            compare(tile.checked, true, "tile follows keep awake");
            tile.clicked();
            compare(IdleControl.keepAwake, false, "tile turns it off");
            compare(tile.checked, false);
            tile.clicked();
            compare(IdleControl.keepAwake, true, "tile turns it on");
            panel.close();

            mouseClick(indicator);
            compare(IdleControl.keepAwake, false, "clicking the indicator turns it off");
            tryVerify(() => indicator.implicitWidth === 0 && !indicator.visible, 3000, "indicator hides");
            compare(shell.said.length, 4);
            console.log("KEEP_AWAKE_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 1000; onTriggered: { try { test.check(); } catch (error) { console.log("KEEP_AWAKE_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: { Colors.exportSystemTheme = false; SystemSounds.controls = false; }
}
