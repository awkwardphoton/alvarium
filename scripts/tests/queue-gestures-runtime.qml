import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "modules/music" as Music
Scope {
    Controls.ApplicationWindow {
        visible:true;width:600;height:500
        Music.QueueListItem {
            id:row;width:360;index:1;queueLength:5
            modelData:({title:"Test song",artist:"Artist",duration:230})
        }
        SignalSpy { id:moves;target:row;signalName:"moveRequested" }
        SignalSpy { id:removes;target:row;signalName:"removeRequested" }
        Timer { interval:200;running:true;onTriggered:tests.check() }
        TestCase {
            id:tests;when:false
            function drag(item,x,y,dx,dy) {
                mousePress(item,x,y);mouseMove(item,x+dx/3,y+dy/3,30);mouseMove(item,x+dx,y+dy,30);mouseRelease(item,x+dx,y+dy);
            }
            function check() {
                const handle=findChild(row,"queueReorder1");verify(!!handle);compare(handle.symbol,"drag_indicator");compare(handle.variant,"standard");
                // Vertical gestures on the body cannot move queue entries.
                drag(row,80,20,0,110);compare(moves.count,0);compare(removes.count,0);
                drag(handle,24,24,0,120);compare(moves.count,1);verify(moves.signalArguments[0][1]>1);verify(!row.reordering);
                handle.forceActiveFocus();keyClick(Qt.Key_Up);compare(moves.count,2);compare(moves.signalArguments[1][1],0);
                // An incomplete horizontal swipe settles back without removing anything.
                drag(row,80,30,50,0);compare(removes.count,0);tryCompare(row,"swipeOffset",0,500);verify(!row.dismissing);
                // A completed swipe animates before changing the queue.
                drag(row,80,30,170,0);verify(row.dismissing);compare(removes.count,0);verify(row.opacity<1);tryCompare(removes,"count",1,600);compare(row.swipeOffset,row.width);
                row.dismiss();wait(250);compare(removes.count,1);
                // Fresh row state, opposite direction: same motion and completion rule.
                row.dismissing=false;row.swipeOffset=0;
                drag(row,270,30,-170,0);verify(row.dismissing);compare(removes.count,1);tryCompare(removes,"count",2,600);compare(row.swipeOffset,-row.width);
                console.log("QUEUE_GESTURES_RUNTIME_PASS");Qt.quit();
            }
        }
    }
}
