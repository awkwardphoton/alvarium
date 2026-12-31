import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "components" as UI
Scope {
 Controls.ApplicationWindow {
  visible:true;width:800;height:800
  UI.SheetMotion {id:motion;travel:784;sheetHeight:720}
  SignalSpy {id:dismissed;target:motion;signalName:"dismissed"}
  Timer {interval:100;running:true;onTriggered:tests.run()}
  TestCase {
   id:tests;when:false
   function run() {
    Motion.reducedMotion=false;
    console.log("stage open");motion.open();verify(motion.targetOpen);verify(motion.offset>0);
    tryVerify(()=>!motion.moving,4000);
    motion.beginDrag();motion.drag(40);compare(motion.offset,40);
    motion.release(0,false);tryVerify(()=>!motion.moving,4000);compare(dismissed.count,0);
    motion.beginDrag();motion.drag(180);motion.release(0,false);verify(motion.closing);
    tryCompare(dismissed,"count",1,1000);
    console.log("stage interruption");motion.reset();motion.open();wait(30);motion.close();wait(30);motion.open();
    verify(motion.targetOpen);verify(!motion.closing);tryVerify(()=>!motion.moving,4000);
    console.log("stage flick");motion.beginDrag();motion.drag(24);motion.release(1000,false);tryCompare(dismissed,"count",2,1000);
    motion.reset();motion.open();tryVerify(()=>!motion.moving,4000);
    console.log("stage cancel");motion.beginDrag();motion.drag(250);motion.release(2000,true);
    tryVerify(()=>!motion.moving,4000);compare(dismissed.count,2);
    motion.beginDrag();motion.drag(-50);compare(motion.offset,0);motion.release(0,false);
    Motion.reducedMotion=true;motion.close();compare(dismissed.count,3);compare(motion.offset,motion.travel);
    motion.reset();motion.open();compare(motion.offset,0);verify(!motion.moving);
    Motion.reducedMotion=false;
    console.log("LAUNCHER_SHEET_RUNTIME_PASS");Qt.quit();
   }
  }
 }
}
