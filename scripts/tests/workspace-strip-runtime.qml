import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "modules/bar" as Bar
Scope {
 Controls.ApplicationWindow {
  visible:true;width:600;height:100
  Bar.WorkspaceStrip {id:strip}
  Timer {interval:100;running:true;onTriggered:tests.run()}
  TestCase {
   id:tests;when:false
   function item(id,current) {return {id:id,name:String(id),label:String(id),scratchpad:false,current:current};}
   function run() {
    try {
    Colors.exportSystemTheme=false;Motion.reducedMotion=false;
    strip.workspaces=[item(1,false),item(2,true)];
    tryVerify(()=>strip.totalPresence>1.99,4000);
    const kept=findChild(strip,"workspaceIndicator1");verify(kept!==null);
    const old=findChild(strip,"workspaceSlot2");verify(old!==null);
    compare(strip.spacing,Units.dp(2));compare(strip.innerCorner,Units.dp(8));
    compare(kept.leftCorner,kept.height/2);compare(kept.rightCorner,strip.innerCorner);
    const active=findChild(strip,"workspaceIndicator2");
    compare(active.leftCorner,strip.innerCorner);compare(active.leftRadius,active.height/2);compare(active.rightRadius,active.height/2);
    tryVerify(()=>Math.abs(kept.children[0].topRightRadius-strip.innerCorner)<0.05,4000);
    strip.workspaces=[item(1,false),item(3,true)];
    compare(strip.retainedCount,3);verify(findChild(strip,"workspaceSlot2")===old);verify(!old.present);
    compare(findChild(strip,"workspaceIndicator1"),kept);
    compare(strip.lastId,3);compare(findChild(strip,"workspaceIndicator2").rightCorner,strip.innerCorner);
    const added=findChild(strip,"workspaceSlot3");verify(added!==null);verify(added.presence<1);
    wait(50);verify(old.presence>0);verify(old.presence<1);verify(added.presence>0);
    console.log("retiring",old.presence,strip.retainedCount);
    tryCompare(strip,"retainedCount",2,4000);verify(findChild(strip,"workspaceSlot2")===null);
    console.log("rapid");strip.workspaces=[item(1,false),item(4,true)];wait(40);
    strip.workspaces=[item(1,false),item(3,true)];wait(40);
    strip.workspaces=[item(1,false),item(4,true)];
    tryCompare(strip,"retainedCount",2,4000);
    verify(findChild(strip,"workspaceSlot4")!==null);verify(findChild(strip,"workspaceSlot3")===null);
    compare(findChild(strip,"workspaceIndicator1"),kept);
    Motion.reducedMotion=true;
    strip.workspaces=[item(5,true)];wait(50);compare(strip.retainedCount,1);compare(strip.implicitWidth,Units.dp(64));
    Motion.reducedMotion=false;
    console.log("WORKSPACE_STRIP_RUNTIME_PASS");Qt.quit();
    } catch(error) {console.error("STRIP_FAILED",error.stack,"count",strip.retainedCount);Qt.quit();}
   }
  }
 }
}
