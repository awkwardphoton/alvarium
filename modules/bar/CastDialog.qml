pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../.."
import "../../components" as UI

PanelWindow {
    id:root
    property var triggerItem:null
    property var service:Casting
    readonly property bool dialogOpen:dialog.opened
    visible:false
    screen:triggerItem?.QsWindow.window?.screen ?? Quickshell.screens[0] ?? null
    anchors {top:true;bottom:true;left:true;right:true}
    color:"transparent"
    exclusionMode:ExclusionMode.Ignore
    WlrLayershell.namespace:"alvarium-cast-dialog"
    WlrLayershell.layer:WlrLayer.Overlay
    WlrLayershell.keyboardFocus:visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function open(){
        if(visible)return;
        service.refresh();service.scan();visible=true;
        screenChoice.currentIndex=Math.max(0,Quickshell.screens.findIndex(screen=>screen.name===root.screen?.name));
        PanelEffects.show(root,false);
        Qt.callLater(()=>dialog.open());
    }
    function close(){dialog.close();}
    onVisibleChanged:if(!visible)PanelEffects.hide(root)
    Connections {target:PanelEffects;function onCloseRequested(){root.close();}}
    UI.Dialog {
        id:dialog
        parent:root.contentItem
        width:Math.min(Units.dp(480),root.width-Units.dp(48))
        title:"Cast desktop"
        symbol:"cast"
        supportingText:root.service.active
            ? (root.service.state.phase==="casting" ? "Casting to " : root.service.state.phase==="stopping" ? "Stopping · " : "Connecting to ")+root.service.state.device+(root.service.state.detail ? " · "+root.service.state.detail : "")
            : "Choose a Chromecast on the same network."
        acceptText:root.service.active ? "Stop casting" : "Close"
        rejectText:root.service.active ? "Close" : ""
        acceptEnabled:root.service.state.phase!=="stopping"
        closeOnAccept:false
        closePolicy:Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
        onAccepted:{if(root.service.active)root.service.stop();else dialog.close();}
        onClosed:root.visible=false
        UI.TypeText { Layout.fillWidth:true; text:"Screen to share"; typescale:Typography.label.large }
        UI.ComboBox {
            id:screenChoice
            Layout.fillWidth:true
            enabled:!root.service.active
            model:Quickshell.screens.map(screen=>screen.name)
            Accessible.name:"Screen to cast"
        }
        ColumnLayout {
            visible:!root.service.active
            Layout.fillWidth:true
            spacing:0
            UI.Checkbox {id:shareAudio;text:"Share desktop audio";checked:true;Layout.fillWidth:true}
            UI.Checkbox {id:castOnlyAudio;text:"Play audio only on cast device";enabled:shareAudio.checked;Layout.fillWidth:true}
        }
        ColumnLayout {
            visible:!root.service.active
            Layout.fillWidth:true
            spacing:Units.dp(8)
            Repeater {
                model:root.service.devices
                delegate:UI.ListItem {
                    required property var modelData
                    Layout.fillWidth:true
                    text:modelData.name
                    supportingText:modelData.model ?? ""
                    leadingIcon:"tv"
                    backgroundColor:Colors.surfaceContainerHigh
                    enabled:screenChoice.currentIndex>=0
                    onClicked:{root.service.start(modelData,screenChoice.currentText,shareAudio.checked,castOnlyAudio.checked);dialog.close();}
                }
            }
            RowLayout {
                visible:root.service.scanning || root.service.devices.length===0
                Layout.fillWidth:true
                spacing:Units.dp(16)
                UI.LoadingIndicator {visible:root.service.scanning;Layout.preferredWidth:Units.dp(38);Layout.preferredHeight:Units.dp(38)}
                UI.TypeText {
                    Layout.fillWidth:true
                    text:root.service.scanning ? "Searching for devices…" : "No Chromecasts found. Check that your receiver is awake and on the same network."
                    wrapMode:Text.Wrap;typescale:Typography.body.medium;color:Colors.onSurfaceVariant
                }
            }
            UI.Button {text:"Refresh devices";variant:"text";enabled:!root.service.scanning;onClicked:root.service.scan()}
        }
        UI.TypeText {
            Layout.fillWidth:true
            visible:text.length>0
            text:root.service.error || root.service.state.error || ""
            wrapMode:Text.Wrap;color:Colors.error;typescale:Typography.body.medium
        }
        UI.TypeText {
            Layout.fillWidth:true
            text:"Your selected screen is shared, including anything displayed on it. Desktop audio is shared when enabled. Streaming has a short delay."
            wrapMode:Text.Wrap;color:Colors.onSurfaceVariant;typescale:Typography.body.small
        }
    }
}
