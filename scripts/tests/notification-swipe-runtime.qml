import QtQuick
import QtTest
import Quickshell
import "modules/bar" as Bar
ShellRoot {
    QtObject {
        id:notice
        property string appName:"Alvarium Preview"
        property string appIcon:""
        property string desktopEntry:""
        property string summary:"Swipe dismissal test"
        property string body:"This is a fake notification."
        property string image:""
        property int urgency:1
        property int expireTimeout:5000
        property var actions:[]
        property int dismissals:0
        function dismiss(){dismissals++;}
    }
    FloatingWindow {
        visible:true;title:"Alvarium notification gesture validation";implicitWidth:400;implicitHeight:260
        Bar.SwipeNotification {id:row;width:376;notification:notice;persistent:false}
    }
    TestCase {
        id:test;when:false
        function test_swipe(){
            wait(300);
            mousePress(row,100,40,Qt.LeftButton);
            mouseMove(row,120,40,80);
            mouseMove(row,270,40,120);
            mouseRelease(row,270,40,Qt.LeftButton);
            wait(400);
            compare(notice.dismissals,1);
            console.log("NOTIFICATION_SWIPE_PASS");
        }
    }
    Timer {interval:300;running:true;onTriggered:{try{test.test_swipe();}catch(e){console.error("NOTIFICATION_SWIPE_FAIL",e,e.stack);}Qt.quit();}}
}
