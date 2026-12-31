import QtQuick
import QtQuick.Layouts
import QtTest
import Quickshell
import "modules/settings" as Settings
// Settings › User › Google Calendar: the status line for no calendars, a good
// sync and a failed one, and the Save button waiting for an address. Nothing
// is saved, so the real keyring and calendar folder are left alone.
ShellRoot {
 FloatingWindow {implicitWidth:720;implicitHeight:420;color:"#20242a"
  ColumnLayout {anchors.fill:parent;anchors.margins:24
   Settings.GoogleCalendarSection {id:section;Layout.fillWidth:true}
  }
 }
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 function findText(item,text){if(item.text===text&&item.clicked!==undefined)return item;for(const child of item.children ?? []){const r=findText(child,text);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   const status=find(section,"googleCalendarStatus");
   const address=find(section,"googleCalendarAddress");
   // The startup run (no addresses stored) has finished; set the states by hand.
   CalendarEvents.result={ok:true,events:[],google:{feeds:0,ok:true,error:"",synced:0}};wait(100);
   verify(status.text.indexOf("Secret address in iCal format")>=0,status.text);
   compare(findText(section,"Remove").visible,false);
   compare(findText(section,"Save").enabled,false);
   compare(address.echoMode,TextInput.Password);
   address.text="https://calendar.google.com/calendar/ical/x/private-y/basic.ics";wait(50);
   compare(findText(section,"Save").enabled,true);
   address.text="";
   CalendarEvents.result={ok:true,events:[],google:{feeds:2,ok:true,error:"",synced:Date.now()-5*60000}};wait(100);
   compare(status.text,"2 calendars · synced 5 min ago");
   compare(findText(section,"Remove").visible,true);
   section.grabToImage(result=>result.saveToFile("/tmp/alvarium-google-calendar-settings.png"));wait(300);
   CalendarEvents.result={ok:true,events:[],google:{feeds:1,ok:false,error:"Couldn't reach Google Calendar. Check the connection.",synced:0}};wait(100);
   compare(status.text,"Couldn't reach Google Calendar. Check the connection.");
   console.log("GOOGLE_CALENDAR_SETTINGS_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:3000;onTriggered:{try{test.check();}catch(error){console.log("GOOGLE_CALENDAR_SETTINGS_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:Colors.exportSystemTheme=false
}
