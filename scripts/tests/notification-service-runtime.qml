// Copy to the Alvarium root. Run with dbus-run-session -- quickshell -p <test.qml>.
// Uses only the isolated session bus, and never saves notification preferences.
import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "."
ShellRoot {
 Process {id:probe;stdout:StdioCollector {id:result}}
 TestCase {id:test;when:false
  function run(command){probe.command=command;probe.running=true;tryCompare(probe,"running",false,2000);}
  function check(){
   verify(!Quickshell.env("DBUS_SESSION_BUS_ADDRESS").includes("/run/user/"),"Run under dbus-run-session, never on the desktop bus");
   verify(!NotificationCenter.enabled);compare(NotificationCenter.notifications.length,0);run(["busctl","--user","call","org.freedesktop.DBus","/org/freedesktop/DBus","org.freedesktop.DBus","NameHasOwner","s","org.freedesktop.Notifications"]);verify(result.text.includes("false"),"Disabled app must not claim notifications");
   NotificationCenter.enabled=true;wait(250);
   run(["notify-send","--app-name=Alvarium test","First test","Private bus delivery"]);tryCompare(NotificationCenter.historyModel,"count",1,1000);compare(NotificationCenter.popupModel.count,1);
   NotificationCenter.doNotDisturb=true;compare(NotificationCenter.popupModel.count,0);
   run(["notify-send","--app-name=Alvarium test","DND test","Kept in history"]);tryCompare(NotificationCenter.historyModel,"count",2,1000);compare(NotificationCenter.popupModel.count,0);
   NotificationCenter.doNotDisturb=false;run(["notify-send","--app-name=Alvarium test","Final test","Popups restored"]);tryCompare(NotificationCenter.historyModel,"count",3,1000);compare(NotificationCenter.popupModel.count,1);
   NotificationCenter.clearAll();tryCompare(NotificationCenter.historyModel,"count",0,1000);
   console.log("NOTIFICATION_SERVICE_RUNTIME_PASS");
  }
 }
 Timer {running:true;interval:300;onTriggered:{try{test.check();}catch(error){console.log("NOTIFICATION_SERVICE_RUNTIME_FAIL",error,error.stack);}finally{Qt.quit();}}}
}
