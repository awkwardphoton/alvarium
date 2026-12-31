import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
Scope {
    Controls.ApplicationWindow {
        visible:true; width:700; height:300
        UI.ExtendedFab { id:fab; x:30; y:30; text:"Compose"; property int activations:0; onClicked:activations++ }
        Timer { interval:100; running:true; onTriggered:tests.check() }
        TestCase {
            id:tests; when:false
            function check() {
                compare(fab.backgroundColor,UI.Theme.primaryContainer); compare(fab.textColor,UI.Theme.onPrimaryContainer);
                for (let i=0;i<3;++i) {
                    fab.size=i; wait(20);
                    compare(fab.height,[56,80,96][i]); compare(fab.cornerRadius,[16,20,28][i]);
                    compare(fab.iconSize,[24,28,36][i]); compare(fab.leftPadding,[16,26,28][i]);
                    mouseClick(fab);
                }
                compare(fab.activations,3);
                fab.forceActiveFocus(); keyClick(Qt.Key_Space); compare(fab.activations,4);
                fab.enabled=false; mouseClick(fab); compare(fab.activations,4); compare(fab.elevation,0);
                fab.enabled=true; fab.colorStyle="tertiary";
                compare(fab.backgroundColor,UI.Theme.tertiary); compare(fab.textColor,UI.Theme.onTertiary);
                fab.lowered=true; mouseMove(fab, fab.width+50, fab.height+50); wait(20); compare(fab.elevation,1);
                console.log("EXTENDED_FAB_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
