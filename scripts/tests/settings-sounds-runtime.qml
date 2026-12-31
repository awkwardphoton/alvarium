// Copy to the Alvarium root and run on workspace 9. Does not change settings or
// the sound tokens.
import QtQuick
import QtTest
import Quickshell
import "modules/settings" as Settings
// Settings' System sounds page shows Sound Studio, loaded only when opened and
// kept while it has unsaved changes.
ShellRoot {
    Settings.SettingsApp { id: settings }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        function check() {
            const content = settings.settingsWindow.contentItem;
            const loader = find(content, "soundStudio");
            verify(loader && !loader.active, "the studio waits to be opened");
            mouseClick(find(content, "settingsNavigation-sounds"));
            tryCompare(settings, "page", "sounds");
            tryVerify(() => loader.item?.doc, 3000, "the studio loads the tokens");
            const studio = loader.item;
            verify(studio.height > 0 && studio.width > 0);
            verify(find(studio, "piano").visible);
            tryVerify(() => (studio.preview.waveform ?? []).length === 240, 5000, "it previews");
            // Unsaved changes survive leaving the page; a clean studio unloads.
            studio.toggleNote("E5");
            settings.page = "display";
            wait(100);
            verify(loader.active && studio.dirty);
            settings.page = "sounds";
            studio.revert();
            settings.page = "display";
            tryVerify(() => !loader.active, 1000);
            const capture = Quickshell.env("SOUNDS_CAPTURE");
            if (capture) { settings.page = "sounds"; wait(2500); content.grabToImage(result => result.saveToFile(capture)); wait(800); }
            console.log("SETTINGS_SOUNDS_RUNTIME_PASS");
        }
    }
    Timer { interval: 1600; running: true; onTriggered: { try { test.check(); } catch (error) { console.log("SETTINGS_SOUNDS_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    Component.onCompleted: { Colors.exportSystemTheme = false; settings.open(); }
}
