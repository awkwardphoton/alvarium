// Copy to the Alvarium root to run. Prepare /tmp/alvarium-drag-runtime/Target and
// source.txt, with no Target/source.txt; use ALVARIUM_FILES_PREFERENCES=/tmp/alvarium-drag-test.ini.
import QtQuick
import QtTest
import Quickshell
import "modules/files" as Files
ShellRoot {
 Files.FileExplorer {id:files;location:"file:///tmp/alvarium-drag-runtime";grid:true}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   const content=files.fileWindow.contentItem;
   const src=find(content,"fileThumbnail-file:///tmp/alvarium-drag-runtime/source.txt").parent;
   const dst=find(content,"fileThumbnail-file:///tmp/alvarium-drag-runtime/Target").parent;
   const p=src.mapToItem(content,30,25),q=dst.mapToItem(content,45,45);
   mousePress(content,p.x,p.y);mouseMove(content,p.x+25,p.y+10,30);mouseMove(content,p.x+40,p.y+15,30);wait(100);
   console.log("DRAG_START",!!files.activeFileDrag);verify(!!files.activeFileDrag,"Drag starts");
   mouseMove(content,q.x,q.y,100);wait(150);mouseRelease(content,q.x,q.y);wait(1000);
   console.log("DROP_MESSAGE",files.message);verify(files.message.includes("moved"),"Folder drop moves fixture: "+files.message);
   files.refresh();wait(500);
   const folder=find(content,"fileThumbnail-file:///tmp/alvarium-drag-runtime/Target").parent;
   const a=folder.mapToItem(content,30,25);
   mousePress(content,a.x,a.y);mouseMove(content,a.x+25,a.y+10,30);mouseMove(content,100,300,100);wait(100);mouseRelease(content,100,300);wait(700);
   console.log("PIN",files.message,JSON.stringify(files.places));verify(files.places.some(p=>p.path==="/tmp/alvarium-drag-runtime/Target"),"Sidebar folder pin");
   const bookmark=find(content,"fileDrag-/tmp/alvarium-drag-runtime/Target");
   const b=bookmark.mapToItem(content,30,20);
   mousePress(content,b.x,b.y);mouseMove(content,b.x+25,b.y+10,30);mouseMove(content,b.x+40,b.y+15,30);wait(150);
   console.log("BOOKMARK_DRAG",files.draggingPlace);verify(files.draggingPlace,"Bookmark drag starts");
   const preview=find(content,"fileDragPreview-/tmp/alvarium-drag-runtime/Target");
   console.log("PREVIEW_SCALE",preview.scale);verify(preview.scale>1,"Drag preview lifts with spring");
   keyClick(Qt.Key_Escape);mouseRelease(content,b.x+40,b.y+15);wait(700);
   verify(files.places.some(p=>p.path==="/tmp/alvarium-drag-runtime/Target"),"Escape keeps bookmark");
   const c=bookmark.mapToItem(content,30,20);
   mousePress(content,c.x,c.y);mouseMove(content,c.x+25,c.y+10,30);mouseMove(content,c.x+40,c.y+15,30);mouseMove(content,500,350,100);wait(100);mouseRelease(content,500,350);wait(900);
   console.log("UNPIN",files.message,JSON.stringify(files.places));verify(!files.places.some(p=>p.path==="/tmp/alvarium-drag-runtime/Target"));
   console.log("FILES_DRAG_RUNTIME_PASS");Qt.quit();
  }
 }
 Timer {running:true;interval:1500;onTriggered:{try {test.check();} catch(error) {console.log("FILES_DRAG_RUNTIME_FAIL",error,error.stack);} finally {Qt.quit();}}}
}
