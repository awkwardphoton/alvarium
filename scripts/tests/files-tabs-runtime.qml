// Copy to the Alvarium root to run. Prepare /tmp/alvarium-drag-runtime/Target.
// Use ALVARIUM_FILES_PREFERENCES=/tmp/alvarium-tabs-test.ini for isolated settings.
import QtQuick
import QtTest
import Quickshell
import "modules/files" as Files
ShellRoot {
 Files.FileExplorer {id:files;location:"file:///tmp/alvarium-drag-runtime";ipcTarget:"files-tabs-test"}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const result=find(child,name);if(result)return result;}return null;}
 TestCase {id:test;when:false
  function check(){
   compare(files.folderTabs.length,1);
   files.grid=true;files.navigate("file:///tmp/alvarium-drag-runtime/Target");wait(200);
   files.newTab("file:///tmp");wait(300);
   compare(files.folderTabs.length,2);compare(files.activeTab,1);compare(files.location,"file:///tmp");
   files.grid=false;files.selectTab(0);wait(300);
   compare(files.location,"file:///tmp/alvarium-drag-runtime/Target");compare(files.grid,true);compare(files.history[0],"file:///tmp/alvarium-drag-runtime");
   files.back();wait(200);compare(files.location,"file:///tmp/alvarium-drag-runtime");
   files.selectTab(1);wait(200);compare(files.location,"file:///tmp");compare(files.grid,false);
   files.closeTab();wait(200);compare(files.folderTabs.length,1);compare(files.location,"file:///tmp/alvarium-drag-runtime");
   const extra=files.openNewWindow("file:///tmp/alvarium-drag-runtime/Target");wait(400);
   verify(!!extra);compare(extra.location,"file:///tmp/alvarium-drag-runtime/Target");verify(extra.fileWindow.visible);verify(extra.ipcTarget!==files.ipcTarget);
   extra.fileWindow.close();wait(200);
   const content=files.fileWindow.contentItem;
   mouseClick(find(content,"newFolderTab"));wait(250);compare(files.folderTabs.length,2);
   keyClick(Qt.Key_Tab,Qt.ControlModifier);wait(150);compare(files.activeTab,0);
   keyClick(Qt.Key_Tab,Qt.ControlModifier|Qt.ShiftModifier);wait(150);compare(files.activeTab,1);
   compare(find(content,"folderTabs").currentIndex,1);
   mouseClick(find(content,"closeFolderTab"));wait(200);compare(files.folderTabs.length,1);
   compare(files.fileContextMenu.itemAt(0).text,"Open in new tab");
   compare(files.fileContextMenu.itemAt(1).text,"Open in new window");
   files.contextTarget={fileUrl:"file:///tmp/alvarium-drag-runtime/Target",fileIsDir:true};
   files.fileContextMenu.popup(content,350,200);wait(200);mouseClick(files.fileContextMenu.itemAt(0));wait(200);compare(files.folderTabs.length,2);compare(files.location,"file:///tmp/alvarium-drag-runtime/Target");
   console.log("FILES_TABS_RUNTIME_PASS");
  }
 }
 Timer {interval:1200;running:true;onTriggered:{try{test.check();}catch(error){console.log("FILES_TABS_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
