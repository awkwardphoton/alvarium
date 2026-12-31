import QtQuick
import QtTest
import Quickshell
import "modules/bar" as Bar

// The app launcher answers as you type: a sum to copy, emoji, Settings pages,
// all above the apps, and nothing extra for an ordinary app search. Nothing is
// activated, so the clipboard is left alone. Needs the Wayland session.
ShellRoot {
    Bar.AppLauncherPanel { id: launcher; screen: Quickshell.screens[0] }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    function findAll(item, name, found) { if (item.objectName === name) found.push(item); for (const child of item.children ?? []) findAll(child, name, found); return found; }
    TestCase {
        id: test; when: false
        function check() {
            launcher.open();
            const search = find(launcher.contentItem, "launcherSearch");
            const view = find(launcher.contentItem, "launcherAnswers");
            tryVerify(() => launcher.emojiList.length > 1000, 3000, "the emoji load");
            verify(!view.visible, "nothing typed, no answers");
            search.text = "12*7";
            tryVerify(() => find(view, "launcherResult").visible);
            compare(launcher.answers.result.title, "84");
            verify(find(view, "launcherResult").height > 0);
            search.text = "5 km in miles";
            tryCompare(launcher.answers.result, "title", "3.10685596119 mi");
            search.text = "fire";
            tryVerify(() => findAll(view, "launcherEmoji", []).length > 0);
            compare(launcher.answers.emoji[0].emoji, "🔥");
            verify(!launcher.answers.result);
            search.text = "bluetooth";
            tryVerify(() => findAll(view, "launcherPage", []).length === 1);
            compare(launcher.answers.pages[0].id, "devices");
            // An app search shows apps alone.
            search.text = "zzqx";
            tryVerify(() => !view.visible);
            launcher.close();
            console.log("LAUNCHER_ANSWERS_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 1000; onTriggered: { try { test.check(); } catch (error) { console.log("LAUNCHER_ANSWERS_RUNTIME_FAIL", error); } finally { Qt.quit(); } } }
    Component.onCompleted: Colors.exportSystemTheme = false
}
