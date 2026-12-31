import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "modules/bar" as Bar
Scope {
 Controls.ApplicationWindow {
  visible:true;width:900;height:160
  Bar.WorkspaceIndicator {id:workspace;label:"2";x:100;y:16;width:implicitWidth;height:40}
  Bar.WorkspaceIndicator {id:special;scratchpad:true;current:true;label:"Scratchpad";x:160;y:16;width:implicitWidth;height:40}
  Bar.ShelfPillBackground {id:pill;x:220;y:16;width:68;height:40}
  Timer {interval:150;running:true;onTriggered:tests.run()}
  TestCase {
   id:tests;when:false
   function run() {
    Colors.exportSystemTheme=false;Motion.reducedMotion=true;ColorSettings.mode="light";
    compare(workspace.implicitWidth,Units.dp(40));
    compare(workspace.containerColor.toString(),Colors.surfaceContainerLow.toString());
    workspace.current=true;compare(workspace.implicitWidth,Units.dp(64));compare(workspace.containerColor.toString(),Colors.primaryContainer.toString());
    compare(workspace.foregroundColor.toString(),Colors.onPrimaryContainer.toString());
    compare(special.containerColor.toString(),Colors.secondaryContainer.toString());compare(special.foregroundColor.toString(),Colors.onSecondaryContainer.toString());
    pill.hovered=true;compare(pill.stateOpacity,0.08);pill.hovered=false;compare(pill.stateOpacity,0);
    Motion.reducedMotion=false;workspace.current=false;wait(40);workspace.current=true;
    tryVerify(()=>Math.abs(workspace.implicitWidth-Units.dp(64))<0.02,4000);
    compare(workspace.width,workspace.implicitWidth);
    workspace.current=false;
    tryVerify(()=>Math.abs(workspace.implicitWidth-Units.dp(40))<0.02,4000);
    console.log("SHELF_EXPRESSIVE_RUNTIME_PASS");Qt.quit();
   }
  }
 }
}
