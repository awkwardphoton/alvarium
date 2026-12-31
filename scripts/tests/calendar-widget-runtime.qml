import QtQuick
import QtTest
import Quickshell
import "modules/desktop" as Desktop
ShellRoot {
 // A fixed clock and events, set after the startup refresh has finished.
 readonly property date now: new Date(2026,10,8,6,30)
 readonly property var sample: ({ok:true,folder:"/tmp",calendars:1,events:[
  {title:"Dentist",location:"",start:new Date(2026,10,13,14,30).getTime(),end:new Date(2026,10,13,15,15).getTime(),allDay:false},
  {title:"Film night",location:"",start:new Date(2026,10,15,19,30).getTime(),end:new Date(2026,10,15,22).getTime(),allDay:false}]})
 readonly property var sizes: [[2,2],[3,3],[3,4],[2,4],[4,4],[4,2],[6,3],[8,4]]
 function span(cells){return cells*Units.dp(80)+(cells-1)*Units.dp(32);}
 FloatingWindow {implicitWidth:1900;implicitHeight:1300;color:"#5d6b73"
  Flow {id:sheet;anchors.fill:parent;anchors.margins:16;spacing:24
   Repeater {model:sizes
    Desktop.CalendarWidget {required property var modelData;columns:modelData[0];rows:modelData[1];width:span(columns);height:span(rows)}
   }
  }
 }
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 Desktop.CalendarCountdown {id:counter;visible:false}
 TestCase {id:test;when:false
  function check(){
   // Countdowns: minutes, hours, days by calendar date, all-day and in progress.
   const at=(d,h,m)=>new Date(2026,10,d,h,m).getTime();
   const cases=[[at(8,7,0),at(8,8,0),false,"30","min"],[at(8,9,45),at(8,10,0),false,"3","hours"],[at(9,5,0),at(9,6,0),false,"22","hours"],
    [at(13,14,30),at(13,15,15),false,"5","days"],[at(9,0,0),at(10,0,0),true,"1","day"],[at(8,6,0),at(8,7,0),false,"Now",""],[at(8,0,0),at(9,0,0),true,"Today",""]];
   for(const [start,end,allDay,value,unit] of cases){const c=counter.describe({start:start,end:end,allDay:allDay},now);compare(c.value,value);compare(c.unit,unit);}
   CalendarEvents.result=sample;
   const widgets=sheet.children.filter(child=>child.detailed!==undefined);
   for(const widget of widgets)widget.now=now;
   wait(400);
   compare(find(widgets[2],"calendarCountdownValue").text,"5");
   compare(find(widgets[2],"calendarEventTitle").text,"Dentist");
   widgets.forEach(widget=>widget.grabToImage(result=>result.saveToFile("/tmp/alvarium-calendar-widget-"+widget.columns+"x"+widget.rows+".png")));wait(600);
   CalendarEvents.result={ok:true,events:[]};wait(400);
   compare(find(widgets[2],"calendarEventTitle").text,"No events");
   widgets[2].grabToImage(result=>result.saveToFile("/tmp/alvarium-calendar-widget-empty.png"));wait(400);
   console.log("CALENDAR_WIDGET_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:4000;onTriggered:{try{test.check();}catch(error){console.log("CALENDAR_WIDGET_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:Colors.exportSystemTheme=false
}
