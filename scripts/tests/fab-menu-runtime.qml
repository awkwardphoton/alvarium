import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "components" as UI
Scope {
    Controls.ApplicationWindow {
        id:win; readonly property var overlay: Controls.Overlay.overlay; visible:true; width:800; height:700
        UI.FabMenu { id:menu; x:600; y:600; actions:[{text:"One",symbol:"add"},{text:"Disabled",enabled:false},{text:"Three",symbol:"edit"}]; property int chosen:-1; onTriggered:(index,action)=>chosen=index }
        Timer { interval:100; running:true; onTriggered:tests.check() }
        TestCase {
            id:tests; when:false
            function check() {
                mouseClick(menu); tryCompare(menu,"opened",true);
                wait(350);
                const closeControl=findChild(win.overlay,"fab-menu-close");
                compare(Math.round(closeControl.mapToItem(win.overlay,0,0).y),600);
                const first=findChild(win.overlay,"fab-menu-action-0");
                verify(first!==null); verify(first.activeFocus); verify(first.width >= first.implicitWidth);
                keyClick(Qt.Key_Down); compare(win.activeFocusItem.objectName,"fab-menu-action-2");
                keyClick(Qt.Key_Space); compare(menu.chosen,2); tryCompare(menu,"opened",false);
                menu.open(); wait(350); keyClick(Qt.Key_Escape); tryCompare(menu,"opened",false);
                menu.open(); wait(350); mouseClick(win.contentItem,20,20); tryCompare(menu,"opened",false);
                menu.open(); wait(350);
                mouseClick(findChild(win.overlay,"fab-menu-close")); tryCompare(menu,"opened",false);
                menu.enabled=false; menu.open(); verify(!menu.opened);
                console.log("FAB_MENU_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
