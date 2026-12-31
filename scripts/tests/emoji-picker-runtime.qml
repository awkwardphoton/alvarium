import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "modules/bar" as Bar

// The emoji picker opens on Recent, switches categories, searches, moves with
// the arrows and remembers picks. Uses a test recent file in the runtime
// folder and never copies. Needs the Wayland session.
ShellRoot {
    id: shell
    readonly property string recentPath: Quickshell.env("XDG_RUNTIME_DIR") + "/alvarium-emoji-recent-test.json"
    FileView { id: file; path: recentPath; printErrors: false; blockLoading: true; watchChanges: true; onFileChanged: reload() }
    Bar.EmojiPicker { id: picker; screen: Quickshell.screens[0]; recentPath: shell.recentPath }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        function check() {
            tryVerify(() => picker.emojiList.length > 1000, 3000, "the emoji load");
            compare(picker.emojiList.filter(entry => entry[3] === 7).length > 50, true, "symbols are a category");
            picker.recent = [["🎉", "party popper"]];
            picker.open();
            tryVerify(() => picker.visible && find(picker.contentItem, "emojiSearch"), 3000);
            compare(picker.category, 0, "opens on Recent");
            compare(picker.shown.length, 1);
            compare(find(picker.contentItem, "emojiName").text, "Party popper", "the footer names it");
            // Tabs switch categories; the grid follows. The sheet settles first.
            wait(Motion.duration(Motion.durationLong2) + 200);
            mouseClick(find(picker.contentItem, "tab-4"));
            compare(picker.category, 4);
            verify(picker.shown.every(entry => entry[3] === 3), "only food");
            tryVerify(() => picker.shown.some(entry => entry[0] === "🍕"));
            // The arrows move through the grid, a row at a time up and down.
            keyClick(Qt.Key_Right);
            compare(picker.currentEntry, picker.shown[1]);
            keyClick(Qt.Key_Down);
            compare(find(picker.contentItem, "emojiGrid").currentIndex, 1 + find(picker.contentItem, "emojiGrid").columns);
            keyClick(Qt.Key_Tab, Qt.ControlModifier);
            compare(picker.category, 5, "Ctrl+Tab moves on a category");
            // Searching looks through every category, best first.
            find(picker.contentItem, "emojiSearch").text = "heart";
            tryCompare(picker.shown[0], "0", "❤️");
            compare(picker.currentEntry[0], "❤️");
            find(picker.contentItem, "emojiSearch").text = "zzzz";
            tryCompare(picker.shown, "length", 0);
            // Picks are remembered newest first, once each, and saved.
            picker.remember(["😀", "grinning face"]);
            picker.remember(["🎉", "party popper"]);
            compare(picker.recent.map(entry => entry[0]).join(), "🎉,😀");
            tryVerify(() => { try { return JSON.parse(file.text())[0][0] === "🎉"; } catch (error) { return false; } }, 3000, "saved");
            keyClick(Qt.Key_Escape);
            tryVerify(() => !picker.visible, 3000);
            console.log("EMOJI_PICKER_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 1000; onTriggered: { try { test.check(); } catch (error) { console.log("EMOJI_PICKER_RUNTIME_FAIL", error); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
