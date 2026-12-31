pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI

PanelWindow {
    id: root
    property string ipcSuffix: ""
    IpcHandler {
        target: "connected-devices-" + (root.screen?.name ?? "default") + root.ipcSuffix
        function open(): void { root.open(); }
        function close(): void { root.close(); }
    }
    property Item triggerItem
    readonly property var nativeWindow: contentItem.Window.window
    property bool focusArmed: false
    property string shareDevice: ""
    readonly property bool pickerActive: filePicker.running
    visible: false
    anchors { top:true; bottom:true; left:true; right:true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-connected-devices"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible && !pickerActive && !exit.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function open() {
        exit.stop(); visible=true; focusArmed=false;
        PanelEffects.show(root,false); card.opacity=0; card.scale=0.94;
        enter.restart(); arm.restart();
    }
    function chooseFiles(deviceId) {
        shareDevice=deviceId; focusArmed=false; arm.stop();
        // Native dialogs parented to a layer-shell window can stall or crash
        // Qt. Use a separate process and unmap the overlay while it is open.
        visible=false;
        filePicker.running=true;
    }
    function close() {
        if (!visible || pickerActive || exit.running) return;
        focusArmed=false; enter.stop(); PanelEffects.hide(root); exit.restart();
    }
    function toggle() { if (visible && !exit.running) close(); else open(); }
    onVisibleChanged: if (!visible) { PanelEffects.hide(root); focusArmed=false; }
    Connections { target:PanelEffects; function onCloseRequested() { root.close(); } }
    Connections {
        target:root.nativeWindow
        function onActiveChanged() { if(root.focusArmed && !root.pickerActive && !root.nativeWindow.active) root.close(); }
    }
    Timer { id:arm; interval:Motion.durationShort3; onTriggered: { card.forceActiveFocus(); root.focusArmed=true; } }
    Process {
        id:filePicker
        command:["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=Send files to device"]
        property string selection: ""
        onRunningChanged: if(running) selection=""
        stdout: StdioCollector { onStreamFinished:filePicker.selection=text }
        onExited: (code, status) => {
            if(code===0 && selection.length>0) {
                const urls=selection.split("\n").filter(path=>path.length>0).map(path=>"file://"+path.split("/").map(part=>encodeURIComponent(part)).join("/"));
                KDEConnect.request("share",root.shareDevice,urls);
            } else if(code!==0 && code!==1) {
                KDEConnect.notify("Could not open the file picker.");
            }
            root.open();
        }
    }
    PanelDismissArea {
        anchors.fill:parent; panel:card
        active:root.visible && !root.pickerActive && !exit.running
        onDismissRequested:root.close()
    }
    ParallelAnimation {
        id:enter
        NumberAnimation { target:card; property:"opacity"; to:1; duration:Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
        NumberAnimation { target:card; property:"scale"; to:1; duration:Motion.duration(Motion.durationMedium1); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
    }
    ParallelAnimation {
        id:exit
        NumberAnimation { target:card; property:"opacity"; to:0; duration:Motion.duration(Motion.durationShort2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
        NumberAnimation { target:card; property:"scale"; to:0.94; duration:Motion.duration(Motion.durationShort2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
        onFinished:root.visible=false
    }
    Rectangle {
        id:card
        width:Math.min(Units.dp(376),root.width-Units.dp(32))
        height:Math.min(Units.dp(520),content.implicitHeight+Units.dp(32),root.height-Units.shelfHeight-Units.dp(32))
        x:Math.max(Units.dp(16),Math.min(root.width-width-Units.dp(16),(root.triggerItem ? root.triggerItem.mapToItem(null,root.triggerItem.width/2,0).x : root.width/2)-width/2))
        y:root.height-Units.shelfHeight-Units.dp(8)-height
        radius:Units.dp(28)
        color:Colors.surfaceContainer
        SurfaceElevation {anchors.fill:parent;z:-1;radius:card.radius;level:ElevationStyle.floatingSurfaceLevel}
        transformOrigin:Item.Bottom
        focus:true
        Keys.onEscapePressed:root.close()
        Flickable {
            id:scroll
            anchors.fill:parent; anchors.margins:Units.dp(16)
            clip:true; contentHeight:content.implicitHeight
            boundsBehavior:Flickable.StopAtBounds
            ColumnLayout {
                id:content; width:scroll.width; spacing:Units.dp(12)
                RowLayout {
                    Layout.fillWidth:true
                    UI.TypeText { text:"Connected devices"; typescale:Typography.title.medium; Layout.fillWidth:true }
                    UI.AppBarIconButton { symbol:"refresh"; accessibleName:"Refresh devices"; enabled:!KDEConnect.busy; onClicked:KDEConnect.request("refresh") }
                    UI.AppBarIconButton { symbol:"close"; accessibleName:"Close connected devices"; onClicked:root.close() }
                }
                UI.TypeText {
                    Layout.fillWidth:true; wrapMode:Text.Wrap
                    typescale:Typography.body.small; color:Colors.onSurfaceVariant
                    text:KDEConnect.error || "Keep KDE Connect open on your phone and connect both devices to the same network."
                }
                Repeater {
                    model:KDEConnect.devices
                    delegate:UI.Card {
                        id:deviceCard
                        required property var modelData
                        Layout.fillWidth:true
                        UI.TypeText { Layout.fillWidth:true; wrapMode:Text.Wrap; text:deviceCard.modelData.name; typescale:Typography.title.small }
                        UI.TypeText {
                            Layout.fillWidth:true; wrapMode:Text.Wrap; typescale:Typography.body.small; color:Colors.onSurfaceVariant
                            text:!deviceCard.modelData.online ? "Offline" : !deviceCard.modelData.paired ? "Available to pair" : "Connected" + (deviceCard.modelData.charge>=0 ? " · " + deviceCard.modelData.charge + "%" + (deviceCard.modelData.charging ? " · Charging" : "") : "")
                        }
                        RowLayout {
                            visible:deviceCard.modelData.paired
                            UI.Button { text:"Find phone"; symbol:"notifications_active"; variant:"tonal"; enabled:deviceCard.modelData.ring && !KDEConnect.busy; onClicked:KDEConnect.request("ring",deviceCard.modelData.id) }
                            UI.Button { text:"Send files"; symbol:"send"; variant:"tonal"; enabled:deviceCard.modelData.share && !KDEConnect.busy; onClicked:root.chooseFiles(deviceCard.modelData.id) }
                        }
                        UI.Button { visible:!deviceCard.modelData.paired; text:"Pair device"; enabled:deviceCard.modelData.online && !KDEConnect.busy; onClicked:KDEConnect.request("pair",deviceCard.modelData.id) }
                    }
                }
                UI.TypeText { visible:KDEConnect.available && KDEConnect.devices.length===0; Layout.fillWidth:true; wrapMode:Text.Wrap; text:"No devices found. Open KDE Connect on your phone, then refresh to discover it."; typescale:Typography.body.medium }
            }
        }
        UI.ScrollBar { anchors.right:parent.right; anchors.top:parent.top; anchors.bottom:parent.bottom; anchors.margins:Units.dp(8); flickable:scroll }
    }
}
