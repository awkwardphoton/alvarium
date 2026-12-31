import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
Scope {
    Controls.ApplicationWindow {
        visible: true; width: 700; height: 300
        UI.ButtonGroup {
            id: group; x: 20; y: 20
            selection: UI.ButtonGroup.Single
            selectionRequired: true
            UI.Button { id: first; text: "First"; checked: true }
            UI.Button { id: second; text: "Second" }
            UI.Button { id: third; text: "Third" }
        }
        Timer { interval: 100; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function check() {
                compare(group.buttons.length,3);
                mouseClick(first); verify(first.checked);
                mouseClick(second); verify(second.checked); verify(!first.checked);
                for (let i=0;i<5;++i) {
                    group.size=i; wait(20);
                    compare(group.buttonHeight,[32,40,56,96,136][i]);
                    compare(group.squareRadius,[4,8,8,16,20][i]);
                }
                group.size=UI.ButtonGroup.Small;
                group.arrangement=UI.ButtonGroup.Separated; wait(30);
                const before=first.width;
                mousePress(first);
                tryVerify(()=>first.width > before,1000);
                verify(group.widthDelta(second)<0);
                mouseRelease(first);
                group.arrangement=UI.ButtonGroup.Connected;
                mousePress(second); compare(group.widthDelta(second),0); mouseRelease(second);
                compare(group.corner(second,true),group.squareRadius);
                group.checkedShape=UI.ButtonGroup.Round; wait(20);
                compare(group.corner(second,true),group.buttonHeight/2);
                compare(group.corner(third,true),group.squareRadius);
                group.selection=UI.ButtonGroup.Multiple;
                mouseClick(third); verify(third.checked); verify(second.checked);
                mouseClick(second); mouseClick(third); verify(third.checked);
                console.log("BUTTON_GROUP_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
