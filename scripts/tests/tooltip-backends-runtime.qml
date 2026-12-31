// Copy to the Alvarium root and run on workspace 9. Tests both popup backends.
import QtQuick
import QtQuick.Controls
import QtQuick.Window
import QtTest
import Quickshell
import "modules/bar" as Bar
import "components" as UI
ShellRoot {
 ApplicationWindow {id:app;visible:true;width:500;height:350
  Button {id:plainTarget;text:"Plain";x:100;y:180;Bar.StyledToolTip {id:plain;text:"A plain tooltip"}}
  Button {id:richTarget;text:"Rich";x:300;y:180;UI.RichToolTip {id:rich;title:"Rich tooltip";text:"Supporting information"}}
 }
 FloatingWindow {id:shellWindow;visible:true;implicitWidth:500;implicitHeight:250
  Button {id:shellTarget;text:"Shell tooltip";x:100;y:150;Bar.StyledToolTip {id:shellTip;text:"A shell tooltip"}}
 }
 TestCase {id:test;when:false
 function check(){
  plain.visible=true;tryCompare(plain,"popupVisible",true,1500);verify(!plain.useQuickshellPopup);wait(200);plain.popupHost.contentItem.children.find(item=>item.objectName==="styledTooltipSurface").grabToImage(result=>result.saveToFile("/tmp/alvarium-tooltip-plain.png"));wait(100);verify(!!plain.popupHost.contentItem.Window.window,"Application tooltip has a real native window");
  plain.visible=false;wait(100);verify(plain.popupVisible,"Tooltip lingers after hover leaves");tryCompare(plain,"popupVisible",false,2200);
  rich.visible=true;tryCompare(rich,"popupVisible",true,1500);verify(!rich.useQuickshellPopup);verify(rich.popupHost.height>40);wait(200);rich.popupHost.contentItem.children.find(item=>item.objectName==="styledTooltipSurface").grabToImage(result=>result.saveToFile("/tmp/alvarium-tooltip-rich.png"));wait(100);rich.visible=false;
  shellTip.visible=true;tryCompare(shellTip,"popupVisible",true,1500);verify(shellTip.useQuickshellPopup);shellTip.visible=false;
  console.log("TOOLTIP_BACKENDS_RUNTIME_PASS");
 }
 }
 Timer {running:true;interval:400;onTriggered:{try{test.check();}catch(error){console.log("TOOLTIP_BACKENDS_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
