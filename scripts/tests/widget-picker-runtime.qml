import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop
ShellRoot {
 Desktop.DesktopWidgets {id:desktop}
 FloatingWindow {implicitWidth:1100;implicitHeight:760;color:"#5d6b73"
  Desktop.DesktopGrid {id:grid;width:1920;height:1080;visible:false}
  Desktop.WidgetPicker {id:picker;anchors.fill:parent;components:desktop.components;selected:1}
 }
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   const start=[{type:"weather",column:-2,row:-2,columns:2,rows:2}];
   ShellSettings.set("desktop","widgets",start);wait(100);
   // Added widgets land in the first free spot from the top right.
   verify(desktop.add("calendar",3,5,grid));
   compare(DesktopStyle.widgets.length,2);
   const added=grid.resolve(DesktopStyle.widgets[1]);
   compare([added.type,added.column,added.row,added.columns,added.rows],["calendar",grid.columns-3,0,3,5]);
   // Keep adding until the grid is full; the picker then explains why.
   let count=0;while(desktop.add("weather",4,4,grid)&&count<40)count++;
   verify(desktop.pickerMessage.indexOf("no free space")>=0);
   const full=DesktopStyle.widgets.length;
   desktop.remove(1);compare(DesktopStyle.widgets.length,full-1);
   verify(!DesktopStyle.widgets.some(widget=>widget.type==="calendar"));
   console.log("PICKER_COUNTS",grid.columns,grid.rows,full);
   // Previews: one per size the selected type offers.
   compare(picker.entry.type,"calendar");
   wait(300);
   picker.grabToImage(result=>result.saveToFile("/tmp/alvarium-widget-picker.png"));wait(500);
   ShellSettings.set("desktop","widgets",start);wait(200);
   // The type list scrolls when there are more types than fit.
   picker.shown=true;wait(600);
   const kinds=find(picker,"widgetKinds");
   verify(kinds.contentHeight>kinds.height,"more types than fit: "+kinds.contentHeight+" > "+kinds.height);
   verify(kinds.interactive);
   kinds.positionViewAtEnd();wait(100);
   verify(kinds.contentY>0,"the list scrolls to its last type");
   console.log("WIDGET_PICKER_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:3000;onTriggered:{try{test.check();}catch(error){console.log("WIDGET_PICKER_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:Colors.exportSystemTheme=false
}
