// Copy to the Alvarium root to run on workspace 9. Prepare /tmp/alvarium-tab-drag/a
// with one.txt and cancel.txt, plus an empty /tmp/alvarium-tab-drag/b. Use temporary preferences.
import QtQuick
import QtTest
import Quickshell
import "modules/files" as Files
ShellRoot {
 Files.FileExplorer {id:files;location:"file:///tmp/alvarium-tab-drag/a";grid:true;ipcTarget:"files-tab-drag-test"}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   const content=files.fileWindow.contentItem;
   files.newTab("file:///tmp/alvarium-tab-drag/b");wait(300);files.selectTab(0);wait(400);
   const source=find(content,"fileDrag-file:///tmp/alvarium-tab-drag/a/one.txt");
   const tab=find(content,"tab-1");verify(!!tab,"Second tab exists");
   const p=source.mapToItem(content,30,25),q=tab.mapToItem(content,tab.width/2,tab.height/2);
   mousePress(content,p.x,p.y);mouseMove(content,p.x+25,p.y+10,30);mouseMove(content,p.x+40,p.y+15,30);wait(100);
   verify(!!files.activeFileDrag,"Drag starts");
   mouseMove(content,q.x,q.y,30);wait(150);compare(files.activeTab,0,"Hover waits before switching");
   wait(500);console.log("AFTER_HOVER",files.activeTab,!!files.activeFileDrag,files.activeFileDrag?.uri);
   compare(files.activeTab,1,"Hover selects destination tab");verify(!!files.activeFileDrag,"Drag survives source model destruction");
   compare(files.activeFileDrag.uri,"file:///tmp/alvarium-tab-drag/a/one.txt");
   const view=find(content,"filesView");const dest=view.mapToItem(content,view.width/2,view.height/2);
   mouseMove(content,dest.x,dest.y,80);wait(100);mouseRelease(content,dest.x,dest.y);wait(1000);
   console.log("DROP_RESULT",files.message);verify(files.message.includes("moved"),"Drop transfers to destination folder");
   compare(files.location,"file:///tmp/alvarium-tab-drag/b");verify(!files.activeFileDrag,"Drag finishes");
   files.selectTab(0);wait(300);
   const cancelSource=find(content,"fileDrag-file:///tmp/alvarium-tab-drag/a/cancel.txt");
   const a=cancelSource.mapToItem(content,30,25),target=find(content,"tab-1"),b=target.mapToItem(content,target.width/2,target.height/2);
   mousePress(content,a.x,a.y);mouseMove(content,a.x+25,a.y+10,30);mouseMove(content,a.x+40,a.y+15,30);wait(80);
   mouseMove(content,b.x,b.y,30);wait(100);keyClick(Qt.Key_Escape);mouseRelease(content,b.x,b.y);wait(500);
   compare(files.activeTab,0,"Escape cancels pending hover switch");verify(!files.activeFileDrag);
   console.log("FILES_TAB_DRAG_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:1400;onTriggered:{try{test.check();}catch(error){console.log("FILES_TAB_DRAG_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
