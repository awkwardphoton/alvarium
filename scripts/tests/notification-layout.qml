// Headless regression: initial, expanded, and collapsed group gaps must be 4dp.
import QtQuick
import QtQuick.Window
import Quickshell
import "../../modules/bar" as Bar

Scope {
    Window {
        id: testWindow
        visible: false
        width: 411; height: 700
        ListView {
            id: list
            anchors.fill: parent
            spacing: 0
            model: ListModel {
                ListElement { groupKey: "mail" }
                ListElement { groupKey: "mail" }
                ListElement { groupKey: "mail" }
            }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 } }
            Timer { id: reflow; interval: 0; onTriggered: list.forceLayout() }
            delegate: Bar.SwipeNotification {
                required property int index
                width: 379
                onHeightChanged: reflow.restart()
                Component.onCompleted: reflow.restart()
                groupFirst: index === 0
                groupHeading: index === 0 ? "Layout test · 3" : ""
                groupLast: index === 2
                trailingSpacing: groupLast ? 0 : 4
                notification: QtObject {
                    property int id: index + 9000
                    property string appName: "Layout test"
                    property string desktopEntry: ""
                    property string appIcon: "dialog-information"
                    property string summary: "Notification test"
                    property string body: "This is a long expandable notification. It has enough text to wrap across several lines and test how the collapsed body is laid out before the first expansion. The gap must be present immediately, then remain present after expanding and collapsing again."
                    property string image: ""
                    property int urgency: 1
                    property int expireTimeout: 0
                    property var actions: []
                    function dismiss() {}
                }
            }
        }
        function dump(label) {
            const a = list.itemAtIndex(0);
            const b = list.itemAtIndex(1);
            const card = a.children.find(child => "expanded" in child);
            const gap = b.y - (a.y + card.y + card.height);
            if (card.y < 16) throw new Error("Group heading overlaps its card");
            if (Math.abs(gap - 4) > 0.01) throw new Error("Expected 4dp gap, got " + gap);
            console.log("LAYOUT", label, "first", a.y, a.height, "card", card.height, card.implicitHeight, "next", b.y, "gap", b.y - (a.y + card.height));
            return card;
        }
        Timer { interval: 150; running: true; onTriggered: testWindow.visible = true }
        Timer { interval: 500; running: true; onTriggered: { testWindow.dump("initial").expanded = true; } }
        Timer { interval: 1100; running: true; onTriggered: { testWindow.dump("expanded").expanded = false; } }
        Timer { interval: 1600; running: true; onTriggered: { testWindow.dump("collapsed"); Qt.quit(); } }
    }
}
