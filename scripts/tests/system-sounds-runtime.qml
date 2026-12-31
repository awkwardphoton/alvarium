import QtQuick
import QtMultimedia
import QtTest
import Quickshell
import "components" as UI

// Alvarium's sounds load from the built tokens, and the shared controls play them:
// a click for buttons and chips, on and off for switches and checkboxes. The
// Settings toggles silence each kind. Run through run-runtime, so muted.
ShellRoot {
    FloatingWindow {
        implicitWidth: 400; implicitHeight: 300
        Column {
            spacing: 8
            UI.Button { id: button; text: "Button" }
            UI.IconButton { id: iconButton; symbol: "add"; accessibleName: "Add" }
            UI.Chip { id: chip; text: "Chip" }
            UI.Switch { id: toggle }
            UI.Checkbox { id: box }
        }
    }
    TestCase {
        id: test; when: false
        function check() {
            verify(SystemSounds.muted, "tests run quietly");
            tryVerify(() => SystemSounds.ready, 10000, "the sounds convert");
            compare(Object.keys(SystemSounds.effects).sort().join(), SystemSounds.names.slice().sort().join());
            // Each sound points at its WAV. The runner has no audio server, so
            // whether they open a device isn't checked here.
            verify(SystemSounds.names.every(name => SystemSounds.effects[name].source.toString() === "file://" + SystemSounds.cache + "/" + name + ".wav"));
            wait(300); // let the saved settings load before setting them
            SystemSounds.controls = true;
            SystemSounds.notifications = true;
            for (const control of [button, iconButton, chip]) {
                SystemSounds.lastPlayed = "";
                mouseClick(control);
                compare(SystemSounds.lastPlayed, "button-pressed", control + " clicks");
            }
            mouseClick(toggle); compare(SystemSounds.lastPlayed, "switch-on");
            mouseClick(toggle); compare(SystemSounds.lastPlayed, "switch-off");
            mouseClick(box); compare(SystemSounds.lastPlayed, "switch-on");
            // Setting a switch from code is silent.
            SystemSounds.lastPlayed = "";
            toggle.checked = true;
            compare(SystemSounds.lastPlayed, "");
            // Touch sounds off.
            SystemSounds.controls = false;
            mouseClick(button); mouseClick(toggle);
            compare(SystemSounds.lastPlayed, "");
            SystemSounds.notify(true); compare(SystemSounds.lastPlayed, "notification-standard");
            SystemSounds.notify(false); compare(SystemSounds.lastPlayed, "notification-low");
            SystemSounds.notifications = false;
            SystemSounds.lastPlayed = "";
            SystemSounds.notify(true); compare(SystemSounds.lastPlayed, "");
            console.log("SYSTEM_SOUNDS_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 800; onTriggered: { try { test.check(); } catch (error) { console.log("SYSTEM_SOUNDS_RUNTIME_FAIL", error); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
