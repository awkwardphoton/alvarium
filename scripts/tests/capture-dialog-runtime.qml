import QtQuick
import Quickshell
import "modules/bar" as Bar
ShellRoot {
    QtObject {
        id:fakeCast
        property bool active:false
        property bool scanning:true
        property var state:({phase:"idle",device:"",error:""})
        property var devices:[]
        property string error:""
        function refresh(){} function scan(){} function start(){} function stop(){}
    }
    QtObject {
        id:fakeRecord
        property bool active:false
        property bool busy:false
        property var state:({available:true,regionAvailable:true,audioAvailable:true,microphoneAvailable:true,error:""})
        property string error:""
        function refresh(){} function start(){console.error("UNEXPECTED_RECORDING");}
    }
    Bar.CastDialog {id:cast;service:fakeCast}
    Bar.ScreenRecordingDialog {id:record;service:fakeRecord}
    Timer {interval:300;running:true;onTriggered:cast.open()}
    Timer {interval:1100;running:true;onTriggered:{console.log(cast.dialogOpen ? "CAST_DIALOG_OPEN_PASS" : "CAST_DIALOG_OPEN_FAIL");cast.close();}}
    Timer {interval:1500;running:true;onTriggered:record.open()}
    Timer {interval:2300;running:true;onTriggered:{console.log(record.dialogOpen && !cast.visible ? "RECORD_DIALOG_OPEN_PASS" : "RECORD_DIALOG_OPEN_FAIL");record.close();}}
    Timer {interval:2700;running:true;onTriggered:{console.log(!record.visible ? "CAPTURE_DIALOG_CLOSE_PASS" : "CAPTURE_DIALOG_CLOSE_FAIL");Qt.quit();}}
}
