import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "modules/bar" as Bar

// The clipboard panel lists the history pinned first, searches it, and its
// buttons pin, delete and clear through scripts/clipboard-history. Uses a
// test history in the runtime folder. Needs the Wayland session.
ShellRoot {
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/alvarium-clipboard-test"
    readonly property var seed: [
        {id: "a1", kind: "text", file: "a1.txt", time: 1000, pinned: false, text: "git push origin main"},
        {id: "b2", kind: "text", file: "b2.txt", time: 3000, pinned: false, text: "The quick brown fox"},
        {id: "c3", kind: "text", file: "c3.txt", time: 2000, pinned: true, text: "home address line"}
    ]
    FileView { id: writer; printErrors: false }
    function write(name, text) { writer.path = folder + "/" + name; writer.setText(text); }
    Bar.ClipboardPanel { id: panel; screen: Quickshell.screens[0] }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    function rows() {
        const list = find(panel.contentItem, "clipboardList");
        return findAll(list.contentItem, "clipboardRow", []).filter(row => row.visible).sort((a, b) => a.y - b.y);
    }
    TestCase {
        id: test; when: false
        function check() {
            ClipboardHistory.folder = folder;
            for (const entry of seed) write(entry.file, entry.text);
            write("index.json", JSON.stringify(seed));
            wait(200);
            panel.open();
            tryVerify(() => rows().length === 3, 4000, "the history lists");
            compare(rows().map(row => row.entry.id).join(), "c3,b2,a1", "pinned first, then newest");
            verify(rows()[0].current);
            // Searching narrows the list.
            find(panel.contentItem, "clipboardSearch").text = "QUICK";
            tryCompare(panel.shown, "length", 1);
            compare(panel.shown[0].id, "b2");
            find(panel.contentItem, "clipboardSearch").text = "";
            tryVerify(() => rows().length === 3);
            // Pinning and deleting go through the script, and the list follows.
            mouseClick(find(rows()[2], "clipboardPin"));
            tryVerify(() => rows().map(row => row.entry.id).join() === "c3,a1,b2", 4000, "a1 pinned");
            wait(Motion.duration(Motion.durationMedium1) + 100); // the rows finish moving
            mouseClick(find(rows().find(row => row.entry.id === "b2"), "clipboardDelete"));
            tryVerify(() => rows().length === 2, 4000, "b2 deleted");
            ClipboardHistory.pin("a1", false);
            tryVerify(() => !ClipboardHistory.entries.find(entry => entry.id === "a1").pinned, 4000);
            mouseClick(find(panel.contentItem, "clipboardClear"));
            tryVerify(() => rows().map(row => row.entry.id).join() === "c3", 4000, "clearing keeps pinned");
            // Escape closes.
            keyClick(Qt.Key_Escape);
            tryVerify(() => !panel.visible, 3000);
            console.log("CLIPBOARD_PANEL_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 1000; onTriggered: { try { test.check(); } catch (error) { console.log("CLIPBOARD_PANEL_RUNTIME_FAIL", error); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
