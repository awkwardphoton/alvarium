import QtQuick
import QtTest
import Quickshell
import "modules/bar" as Bar
ShellRoot {
    Bar.QuickSettingsPanel {id:panel}
    function find(item,name) { if(item.objectName===name)return item; for(const child of item.children??[]) {const found=find(child,name);if(found)return found;}return null; }
    TestCase {
        id:test; name:"QuickSettingsReorder"; when:false
        function test_drag() {
            panel.persistTileOrder=false;
            panel.open();panel.editing=true;
            wait(600);
            const grid=find(panel.contentItem,"quickSettingsTileGrid");
            verify(grid!==null);
            console.log("GRID_GEOMETRY",grid.width,grid.height,grid.contentX,grid.contentY,grid.itemAtIndex(3).x,grid.itemAtIndex(3).y,grid.itemAtIndex(3).width,grid.itemAtIndex(3).height);
            const key=grid.itemAtIndex(0).key;
            mousePress(grid,80,28,Qt.LeftButton);
            mouseMove(grid,100,40,80);
            console.log("DRAG_ACTIVE",panel.draggingTile);
            mouseMove(grid,grid.cellWidth+80,92,160);
            wait(350);
            mouseRelease(grid,grid.cellWidth+80,92,Qt.LeftButton);
            wait(350);
            console.log("DRAG_RESULT",key,grid.itemAtIndex(0).key,grid.itemAtIndex(3).key,panel.draggingTile);
            compare(grid.itemAtIndex(3).key,key);
            verify(!panel.draggingTile);
            console.log("REORDER_DRAG_PASS");
        }
    }
    Timer {interval:300;running:true;onTriggered:{try{test.test_drag();}catch(e){console.error("REORDER_DRAG_FAIL",e,e.stack);}Qt.quit();}}
}
