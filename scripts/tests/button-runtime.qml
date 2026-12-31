import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
Scope {
    Controls.ApplicationWindow {
        visible: true; width: 1000; height: 400
        UI.Button { id: button; x:20; y:20; text:"Button"; symbol:"add" }
        Timer { interval:100; running:true; onTriggered:tests.check() }
        TestCase {
            id:tests; when:false
            function check() {
                compare(button.variant,"filled"); compare(button.backgroundColor,UI.Theme.primary);
                for (let i=0;i<5;++i) {
                    button.size=i; wait(20);
                    compare(button.visualHeight,[32,40,56,96,136][i]);
                    compare(button.height,Math.max(48,button.visualHeight));
                    compare(button.squareRadius,[12,12,16,28,28][i]);
                    compare(button.iconSize,[20,20,24,32,40][i]);
                    mousePress(button); compare(button.standaloneRadius,[8,8,12,16,16][i]); mouseRelease(button);
                }
                button.size=1; button.checkable=true;
                for (const style of ["elevated","filled","tonal","outlined"]) {
                    button.variant=style; button.checked=false; mouseClick(button); verify(button.checked);
                    compare(button.standaloneRadius,12);
                    if (style==="tonal") { compare(button.backgroundColor,UI.Theme.secondary); compare(button.textColor,UI.Theme.onSecondary); }
                    if (style==="outlined") compare(button.backgroundColor,UI.Theme.inverseSurface);
                }
                button.shape=UI.Button.Square; compare(button.standaloneRadius,20);
                button.enabled=false; const was=button.checked; mouseClick(button); compare(button.checked,was);
                compare(button.textColor.a.toFixed(2),"0.38");
                button.enabled=true; button.checkable=false; button.variant="text"; compare(button.backgroundColor.a,0);
                button.forceActiveFocus(); keyClick(Qt.Key_Space);
                console.log("BUTTON_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
