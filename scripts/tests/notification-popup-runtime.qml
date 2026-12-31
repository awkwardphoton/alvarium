import QtQuick
import Quickshell
import "modules/bar" as Bar
ShellRoot {
    QtObject {
        id:mock
        property bool shadeOpen:false
        property bool doNotDisturb:false
        property var popupModel:records
        property var receivedTimes:({})
        function hidePopup(id) { for(let i=records.count-1;i>=0;i--)if(records.get(i).notificationId===id)records.remove(i); }
    }
    ListModel {id:records;dynamicRoles:true}
    QtObject {
        id:notice
        property string appName:"Alvarium Preview"
        property string appIcon:""
        property string desktopEntry:""
        property string summary:"Notification preview"
        property string body:"Swipe this notification or use its dismiss button."
        property string image:""
        property int urgency:1
        property int expireTimeout:5000
        property var actions:[]
        function dismiss(){mock.hidePopup(1);}
    }
    Bar.NotificationPopups {id:popups;center:mock}
    Timer {interval:300;running:true;onTriggered:records.append({notificationId:1,notificationObject:notice})}
    Timer {interval:1200;running:true;onTriggered:{console.log(popups.popupVisible ? "POPUP_SHOW_PASS" : "POPUP_SHOW_FAIL");mock.doNotDisturb=true;}}
    Timer {interval:1500;running:true;onTriggered:{console.log(!popups.popupVisible ? "POPUP_DND_PASS" : "POPUP_DND_FAIL");records.clear();mock.doNotDisturb=false;}}
    Timer {interval:2200;running:true;onTriggered:{console.log(!popups.popupVisible ? "POPUP_EMPTY_PASS" : "POPUP_EMPTY_FAIL");Qt.quit();}}
}
