import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "."
import "modules/music" as Music
import "components" as UI
import "modules/music/Queue.js" as Queue
Scope {
 Controls.ApplicationWindow {
    visible:true;width:800;height:650
    Item {
        id:stage;anchors.fill:parent
        Music.QueueList {
            id:list;width:360;height:400;currentIndex:1
            queue:[{url:"a",title:"A",artist:"Artist"},{url:"b",title:"B",artist:"Artist"},{url:"c",title:"C",artist:"Artist"}]
            onMoveRequested:(from,to)=> { const result=Queue.move(queue,currentIndex,from,to);queue=result.items;currentIndex=result.index; }
        }
    }
    UI.ScrollBar {id:scrollbar;x:400;height:400;flickable:list;onInteractionStarted:list.cancelAutoScroll()}
    SignalSpy { id:moves;target:list;signalName:"moveRequested" }
    Timer {interval:200;running:true;onTriggered:tests.check()}
    TestCase {
        id:tests;when:false
        function trackVisible(index) {const top=list.inset+index*list.pitch;return top>=list.contentY-0.5 && top+list.rowHeight<=list.contentY+list.height+0.5;}
        function check() {
            const first=findChild(list,"queueRow0"),middle=findChild(list,"queueRow1"),last=findChild(list,"queueRow2");
            compare(first.list.style,"segmented");compare(first.topCorner,16);compare(first.bottomCorner,4);compare(middle.topCorner,4);compare(last.bottomCorner,16);
            const handle=findChild(first,"queueReorder0"),point=handle.mapToItem(stage,handle.width/2,handle.height/2);
            mousePress(stage,point.x,point.y);mouseMove(stage,point.x,point.y+30,30);mouseMove(stage,point.x,point.y+150,30);
            console.log("drag tracking",list.pointerTop,point.y);verify(Math.abs(list.pointerTop-158)<2);verify(list.dragActive);verify(first.lifted);compare(list.dragTo,2);compare(first.topCorner,16);compare(first.bottomCorner,16);
            verify(Math.abs(first.y+first.dragOffset-list.pointerTop)<1);
            wait(100);verify(middle.y<82);compare(moves.count,0);
            mouseRelease(stage,point.x,point.y+150);wait(30);
            compare(moves.count,1);verify(!list.dragActive);compare(list.queue[2].url,"a");compare(list.currentIndex,0);
            // The same delegate survives the reorder and springs into its new slot.
            compare(findChild(list,"queueRow2"),first);
            tryVerify(()=>Math.abs(first.dragOffset)<0.5 && Math.abs(first.y-156)<0.5,4000);
            list.beginDrag(first);list.updateDrag(-80);list.endDrag(true);compare(moves.count,1);compare(list.queue[2].url,"a");
            Motion.reducedMotion=true;list.queue=list.queue.concat([{url:"d",title:"D"}]);wait(20);compare(findChild(list,"queueRow3").y,230);Motion.reducedMotion=false;
            list.height=160;list.queue=Array.from({length:12},(_,i)=>({url:"track-"+i,title:"Track "+i}));list.currentIndex=10;
            console.log("queue scroll: next to 10");tryVerify(()=>trackVisible(10),4000);
            verify(8+10*list.pitch>=list.contentY-1);verify(8+10*list.pitch+list.rowHeight<=list.contentY+list.height+1);
            list.currentIndex=1;tryVerify(()=>trackVisible(1),4000);
            // Returning to Now Playing must reveal an off-screen active track too.
            list.visible=false;list.currentIndex=11;wait(20);list.visible=true;tryVerify(()=>trackVisible(11),4000);
            list.currentIndex=5;wait(30);scrollbar.setOffset(0);wait(300);compare(list.contentY,0);
            console.log("EXPRESSIVE_QUEUE_RUNTIME_PASS");Qt.quit();
        }
    }
 }
}
