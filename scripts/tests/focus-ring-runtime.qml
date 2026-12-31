import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
import "."
// Tabbing reaches every control with a visible Material focus ring; pointer focus shows none.
Scope {
    Controls.ApplicationWindow {
        id: window; visible: true; width: 1400; height: 900
        Column {
            id: stage
            x: 24; y: 24; spacing: 20
            Row {
                spacing: 24
                UI.Button { objectName: "button"; text: "Button" }
                UI.Checkbox { id: checkbox; objectName: "checkbox"; text: "Checkbox" }
                UI.RadioButton { objectName: "radio"; text: "Radio" }
                UI.Switch { objectName: "switch" }
                UI.Chip { objectName: "chip"; text: "Chip"; variant: "filter" }
                UI.Slider { objectName: "slider"; width: 160 }
            }
            UI.Sliders { objectName: "sliders"; width: 300 }
            UI.Tabs { objectName: "tabs"; width: 400; tabs: [{text: "One"}, {text: "Two"}] }
            UI.NavigationBar { objectName: "navigationBar"; width: 400; destinations: [{text: "Home", icon: "home"}, {text: "Files", icon: "folder"}] }
            Row {
                spacing: 24; height: 300
                UI.NavigationRail { objectName: "navigationRail"; height: 300; destinations: [{text: "Home", icon: "home"}, {text: "Files", icon: "folder"}] }
                UI.NavigationDrawer { objectName: "navigationDrawer"; height: 300; destinations: [{text: "Inbox", icon: "inbox"}, {text: "Sent", icon: "send"}] }
                UI.PaneResizeHandle { objectName: "paneHandle"; height: 200 }
            }
        }
        TestCase {
            id: tests; when: false
            function walk(item, test, out) { if (test(item)) out.push(item); for (const child of item.children ?? []) walk(child, test, out); return out; }
            function hasRing(item) { return walk(item, i => i.objectName === "focusRing" && i.visible, []).length > 0; }
            function owner(item) { for (let i = item; i; i = i.parent) if (i.objectName) return i.objectName; return "?"; }
            function isTextInput(item) { const name = String(item); return name.startsWith("QQuickTextInput") || name.startsWith("QQuickTextField") || name.indexOf("TextField") >= 0; }
            function expect(condition, message) { if (!condition) console.log("FOCUS_RING_CHECK", message); verify(condition, message); }
            function check() {
                const reached = {};
                window.contentItem.forceActiveFocus();
                for (let step = 0; step < 40; ++step) {
                    keyClick(Qt.Key_Tab);
                    const focused = window.activeFocusItem;
                    if (!focused || isTextInput(focused)) continue;
                    const name = owner(focused);
                    expect(hasRing(focused), "no focus ring on " + name + " (" + focused + ")");
                    reached[name] = true;
                }
                for (const name of ["button", "checkbox", "radio", "switch", "chip", "slider", "sliders", "tab-0", "navigationBar", "navigationRail", "navigationDrawer", "paneHandle"])
                    expect(reached[name], "Tab never reached " + name + "; reached " + Object.keys(reached));
                mouseClick(checkbox);
                expect(checkbox.activeFocus || !checkbox.focusPolicy, "checkbox did not take focus on click");
                expect(!hasRing(checkbox), "pointer focus showed a ring");
                console.log("FOCUS_RING_RUNTIME_PASS");
            }
        }
        Timer { running: true; interval: 600; onTriggered: { try { tests.check(); } catch (error) { console.log("FOCUS_RING_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
    }
}
