// Copy to the Alvarium root and run on workspace 9. Does not change settings.
import QtQuick
import QtTest
import Quickshell
import "modules/settings" as Settings
ShellRoot {
 Settings.SettingsApp {id:settings}
 function find(item,name){if(item.objectName===name)return item;for(const child of item.children ?? []){const r=find(child,name);if(r)return r;}return null;}
 TestCase {id:test;when:false
  function check(){
   compare(settings.pages.length,17);compare(settings.pages.map(item=>item.group).join(","),"0,0,1,1,2,2,2,2,2,2,2,3,3,3,3,3,4");
   const content=settings.settingsWindow.contentItem;
   for(const page of settings.pages.filter(item=>!item.parent)){const row=find(content,"settingsNavigation-"+page.id);verify(!!row,page.title);compare(row.text,page.title);compare(row.supportingText,page.subtitle);}
   mouseClick(find(content,"settingsNavigation-network"));wait(200);compare(settings.page,"network");
   mouseClick(find(content,"settingsNavigation-devices"));wait(200);compare(settings.page,"devices");
   settings.page="user";wait(100);settings.page="storage";wait(100);verify(!!settings.systemInfo.storage);
   console.log("SETTINGS_NAV_RUNTIME_PASS");
  }
 }
 Timer {interval:1600;running:true;onTriggered:{try{test.check();}catch(error){console.log("SETTINGS_NAV_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
 Component.onCompleted:settings.open()
}
