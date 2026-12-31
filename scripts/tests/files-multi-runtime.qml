// Copy to the Alvarium root to run on workspace 9. Prepare /tmp/alvarium-multi-src
// with a.txt, b.txt and c.txt; keep /tmp/alvarium-multi-dst empty. Use temporary preferences.
import QtQuick
import QtTest
import Quickshell
import "modules/files" as Files
ShellRoot {
 Files.FileExplorer {id:files;location:"file:///tmp/alvarium-multi-src";grid:true;ipcTarget:"files-multi-test"}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
 function check(){
  const content=files.fileWindow.contentItem;
  const a=find(content,"fileDrag-file:///tmp/alvarium-multi-src/a.txt"),b=find(content,"fileDrag-file:///tmp/alvarium-multi-src/b.txt");
  mouseClick(a,30,25);compare(files.selectedUrls.length,1);
  mouseClick(b,30,25,Qt.LeftButton,Qt.ControlModifier);compare(files.selectedUrls.length,2);
  mouseClick(a,30,25,Qt.LeftButton,Qt.ControlModifier);compare(files.selectedUrls.length,1);verify(files.selectedUrls[0].endsWith("b.txt"));
  const view=find(content,"filesView"),start=view.mapToItem(content,view.width-10,view.height-30),end=view.mapToItem(content,1,1);
  mousePress(content,start.x,start.y);mouseMove(content,end.x,end.y,100);mouseRelease(content,end.x,end.y);wait(100);
  console.log("RUBBER",JSON.stringify(files.selectedUrls));compare(files.selectedUrls.length,3,"Rubber band selects all three");
  keyClick(Qt.Key_Escape);compare(files.selectedUrls.length,0);
  keyClick(Qt.Key_A,Qt.ControlModifier);console.log("SELECT_ALL",JSON.stringify(files.selectedUrls));compare(files.selectedUrls.length,3,"Ctrl+A selects all");
  files.grid=false;wait(150);
  const listStart=view.mapToItem(content,view.width-10,view.height-30),listEnd=view.mapToItem(content,1,1);
  mousePress(content,listStart.x,listStart.y);mouseMove(content,listEnd.x,listEnd.y,100);mouseRelease(content,listEnd.x,listEnd.y);wait(80);
  console.log("LIST_RUBBER",JSON.stringify(files.selectedUrls));compare(files.selectedUrls.length,3,"Rubber band works in list mode");
  files.grid=true;wait(150);
  mouseClick(a,30,25);mouseClick(b,30,25,Qt.LeftButton,Qt.ControlModifier);
  files.newTab("file:///tmp/alvarium-multi-dst");wait(300);files.selectTab(0);wait(300);compare(files.selectedUrls.length,2,"Tab restores selection");
  const source=find(content,"fileDrag-file:///tmp/alvarium-multi-src/a.txt"),tab=find(content,"tab-1");
  const p=source.mapToItem(content,30,25),q=tab.mapToItem(content,tab.width/2,tab.height/2);
  mousePress(content,p.x,p.y);mouseMove(content,p.x+25,p.y+10,30);mouseMove(content,p.x+40,p.y+15,30);wait(80);
  verify(!!files.activeFileDrag);compare(files.activeFileDrag.uris.length,2,"Both selected files are dragged");
  mouseMove(content,q.x,q.y,30);wait(550);compare(files.activeTab,1);
  const destination=view.mapToItem(content,view.width/2,view.height/2);
  mouseMove(content,destination.x,destination.y,80);mouseRelease(content,destination.x,destination.y);wait(1000);
  console.log("MULTI_DROP",files.message);verify(files.message.includes("2 item(s) moved"));
  console.log("FILES_MULTI_RUNTIME_PASS");
 }
 }
 Timer {running:true;interval:1200;onTriggered:{try{test.check();}catch(error){console.log("FILES_MULTI_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
