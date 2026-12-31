pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import "../.."
import "../../components" as UI

PanelWindow {
    id:root
    property var triggerItem:null
    property var service:ScreenRecording
    property var pendingRecording:null
    readonly property bool dialogOpen:dialog.opened
    visible:false
    screen:triggerItem?.QsWindow.window?.screen ?? Quickshell.screens[0] ?? null
    anchors { top:true; bottom:true; left:true; right:true }
    color:"transparent"
    exclusionMode:ExclusionMode.Ignore
    WlrLayershell.namespace:"alvarium-recording-dialog"
    WlrLayershell.layer:WlrLayer.Overlay
    WlrLayershell.keyboardFocus:visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function open() {
        if(visible) return;
        service.refresh(); options.reset(); pendingRecording=null;
        visible=true;
        PanelEffects.show(root,false);
        Qt.callLater(()=>dialog.open());
    }
    function close() { dialog.close(); }
    onVisibleChanged:if(!visible)PanelEffects.hide(root)
    Connections { target:PanelEffects; function onCloseRequested(){root.close();} }
    Timer {
        id:beginRecording
        interval:Motion.durationShort1
        onTriggered:{
            const request=root.pendingRecording;
            root.pendingRecording=null;
            if(request) root.service.start(request.mode,request.output,request.audio,request.delay,request.microphone);
        }
    }
    UI.Dialog {
        id:dialog
        parent:root.contentItem
        width:Math.min(Units.dp(480),root.width-Units.dp(48))
        title:"Screen recording"
        symbol:"videocam"
        acceptText:"Start recording"
        rejectText:"Cancel"
        acceptEnabled:options.canStart
        closeOnAccept:false
        closePolicy:Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
        onAccepted:options.submit()
        onRejected:root.pendingRecording=null
        onClosed:{root.visible=false;if(root.pendingRecording)beginRecording.restart();}
        RecordingOptions {
            id:options
            width:parent.width
            service:root.service
            defaultOutput:root.screen?.name ?? ""
            onStartRequested:(mode,output,audio,delay,microphone)=>{
                root.pendingRecording={mode,output,audio,delay,microphone};
                dialog.close();
            }
        }
    }
}
