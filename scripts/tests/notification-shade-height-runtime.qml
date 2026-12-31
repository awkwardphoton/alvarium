import QtQuick
import Quickshell
import "modules/bar" as Bar
ShellRoot {
    ListModel {id:records;dynamicRoles:true}
    QtObject {
        id:notice
        property int id:1
        property string appName:"Alvarium test"
        property string appIcon:""
        property string desktopEntry:""
        property string summary:"Notification sizing preview"
        property string body:"A notification used to validate the shade height."
        property string image:""
        property int urgency:1
        property int expireTimeout:0
        property var actions:[]
        function dismiss(){}
    }
    Bar.NotificationShade {id:shade;notificationModel:records}
    property real emptyHeight:0
    Timer {interval:300;running:true;onTriggered:{shade.open();}}
    Timer {interval:900;running:true;onTriggered:{emptyHeight=shade.shadeHeight;records.append({notificationId:1,notificationObject:notice,groupKey:"test",firstInGroup:true,lastInGroup:true});}}
    Timer {interval:1500;running:true;onTriggered:{for(let i=2;i<14;i++)records.append({notificationId:i,notificationObject:notice,groupKey:"test",firstInGroup:true,lastInGroup:true});}}
    Timer {interval:2300;running:true;onTriggered:{console.log(shade.shadeHeight>emptyHeight && Math.abs(shade.shadeHeight-shade.maximumShadeHeight)<1 ? "SHADE_HEIGHT_PASS" : "SHADE_HEIGHT_FAIL",emptyHeight,shade.shadeHeight,shade.maximumShadeHeight);records.clear();}}
    Timer {interval:3200;running:true;onTriggered:{console.log(Math.abs(shade.shadeHeight-emptyHeight)<1 ? "SHADE_SHRINK_PASS" : "SHADE_SHRINK_FAIL");Qt.quit();}}
}
