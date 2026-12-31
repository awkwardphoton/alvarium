import QtQuick
import QtTest
import Quickshell
import Quickshell.Wayland
import "modules/bar" as Bar
import "."
Scope {
 Bar.AppLauncherPanel {id:launcher}
 Timer {interval:100;running:true;onTriggered:tests.run()}
 TestCase {
  id:tests;parent:launcher.contentItem;when:false
  function run() {
   try {
   console.log("native open");
   launcher.open();wait(1900);
   const surface=findChild(launcher.contentItem,"launcherSheetSurface");
   const handle=findChild(launcher.contentItem,"launcherSheetDragArea");
   const list=findChild(launcher.contentItem,"launcherAppList");
   verify(surface!==null);verify(handle!==null);verify(list!==null);
   verify(Math.abs(surface.y-(launcher.height-Units.shelfHeight-Units.dp(8)-surface.height))<1);
   const origin=surface.y;
   console.log("native short drag");mousePress(handle,handle.width/2,18);mouseMove(handle,handle.width/2,33,100);mouseMove(handle,handle.width/2,65,100);wait(30);verify(surface.y>origin+10);wait(200);mouseRelease(handle,handle.width/2,65);
   wait(1600);console.log("after short drag",launcher.visible,surface.y-origin);verify(launcher.visible);verify(Math.abs(surface.y-origin)<1);
   surface.grabToImage(result=>result.saveToFile(decodeURIComponent(Qt.resolvedUrl("artifacts/launcher-sheet/preview.png").toString().replace(/^file:\/\//, ""))));wait(100);
   console.log("native list scroll");mousePress(list,10,150);mouseMove(list,10,30,160);mouseRelease(list,10,30);wait(150);
   verify(Math.abs(surface.y-origin)<1);verify(launcher.visible);
   console.log("native long drag");mousePress(handle,handle.width/2,18);mouseMove(handle,handle.width/2,40,100);mouseMove(handle,handle.width/2,230,200);mouseRelease(handle,handle.width/2,230);
   wait(400);verify(!launcher.visible);
   console.log("native outside");launcher.open();wait(1700);mouseClick(launcher.contentItem,5,5);wait(400);verify(!launcher.visible);
   console.log("LAUNCHER_SHEET_NATIVE_PASS");Qt.quit();
   } catch(error) {console.error("NATIVE_TEST_FAILED",error.stack);launcher.close();Qt.quit();}
  }
 }
}
