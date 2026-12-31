import QtQuick
import Quickshell
import "modules/bar" as Bar
ShellRoot {
    QtObject {
        id:notice
        property string appName:"Alvarium test"
        property string appIcon:""
        property string desktopEntry:""
        property string summary:"Expansion preview"
        property string body:"A longer notification to check how multiple lines of text unfold. The content should stay aligned, reveal smoothly, and settle without jumping. Further text makes the collapsed and expanded states clearly different."
        property string image:""
        property int urgency:1
        property int expireTimeout:0
        property var actions:[{identifier:"reply",text:"Reply",invoke:()=>{}}]
        function dismiss(){}
    }
    FloatingWindow {
        visible:true;title:"Notification expansion validation";implicitWidth:410;implicitHeight:480
        Bar.NotificationCard {id:card;notification:notice;width:376;height:implicitHeight;persistent:true;x:16;y:16}
    }
    property real collapsedHeight:0
    property real halfwayHeight:0
    Timer {interval:400;running:true;onTriggered:{collapsedHeight=card.height;card.expanded=true;}}
    Timer {interval:500;running:true;onTriggered:halfwayHeight=card.height}
    Timer {interval:850;running:true;onTriggered:{console.log(halfwayHeight>collapsedHeight && card.height>=halfwayHeight ? "EXPANSION_GROW_PASS" : "EXPANSION_GROW_FAIL");card.expanded=false;}}
    Timer {interval:900;running:true;onTriggered:card.expanded=true}
    Timer {interval:950;running:true;onTriggered:card.expanded=false}
    Timer {interval:1350;running:true;onTriggered:{console.log(Math.abs(card.height-collapsedHeight)<1 && card.expansion===0 ? "EXPANSION_REVERSE_PASS" : "EXPANSION_REVERSE_FAIL");Qt.quit();}}
}
