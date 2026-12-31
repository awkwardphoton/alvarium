pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."

Scope {
    id:root
    property var center:NotificationCenter
    readonly property bool popupVisible:popupWindow.visible
    readonly property int popupCount:center.popupModel.count
    property bool showing:false
    function syncWindow() {
        if(center.shadeOpen || center.doNotDisturb) { closeDelay.stop(); showing=false; }
        else if(popupCount>0) { closeDelay.stop(); showing=true; }
        else if(showing) closeDelay.restart();
    }
    onPopupCountChanged:syncWindow()
    Component.onCompleted:syncWindow()
    Connections {
        target:root.center
        function onShadeOpenChanged() { root.syncWindow(); }
        function onDoNotDisturbChanged() { root.syncWindow(); }
    }
    Timer { id:closeDelay; interval:Motion.duration(Motion.durationMedium2)+32; onTriggered:root.showing=false }
    PanelWindow {
        id:popupWindow
        screen:Quickshell.screens[0] ?? null
        // Model signals decide mapping independently of ListView layout. This
        // avoids the visibility/contentHeight dependency cycle on empty stacks.
        visible:root.showing
        anchors { top:true; right:true }
        margins.top:Math.max(0,Units.topBarHeight-ElevationStyle.panelPadding)
        margins.right:Math.max(0,Units.dp(24)-ElevationStyle.panelPadding)
        implicitWidth:Units.dp(376)+ElevationStyle.panelPadding*2
        implicitHeight:Math.max(1,(screen?.height ?? 1080)-Units.topBarHeight-Units.shelfHeight-Units.dp(32))
        color:"transparent"
        exclusionMode:ExclusionMode.Ignore
        WlrLayershell.namespace:"alvarium-notification-popups"
        WlrLayershell.layer:WlrLayer.Overlay
        WlrLayershell.keyboardFocus:WlrKeyboardFocus.None
        mask:Region { item:inputArea }
        property real retainedHeight:1
        Item {
            id:inputArea
            x:ElevationStyle.panelPadding
            y:ElevationStyle.panelPadding
            width:stack.width
            height:Math.min(stack.height,Math.max(stack.contentHeight,closeDelay.running ? popupWindow.retainedHeight : 0))
        }
        ListView {
            id:stack
            anchors.fill:parent
            anchors.margins:ElevationStyle.panelPadding
            clip:false
            spacing:Units.dp(8)
            boundsBehavior:Flickable.StopAtBounds
            interactive:contentHeight>height
            onContentHeightChanged: if(contentHeight>0) popupWindow.retainedHeight=contentHeight
            model:root.center.popupModel
            cacheBuffer:popupWindow.implicitHeight*2
            delegate:SwipeNotification {
                required property var notificationObject
                required property int notificationId
                notification:notificationObject
                persistent:false
                receivedAt:root.center.receivedTimes[notificationId] ?? Date.now()
                onPopupExpired:root.center.hidePopup(notificationId)
                width:stack.width
            }
            add:Transition {
                ParallelAnimation {
                    NumberAnimation { property:"x"; from:Units.dp(40); to:0; duration:Motion.duration(Motion.durationMedium4); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                    NumberAnimation { property:"opacity"; from:0; to:1; duration:Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                }
            }
            populate:Transition {
                ParallelAnimation {
                    NumberAnimation { property:"x"; from:Units.dp(40); to:0; duration:Motion.duration(Motion.durationMedium4); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                    NumberAnimation { property:"opacity"; from:0; to:1; duration:Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                }
            }
            remove:Transition {
                ParallelAnimation {
                    NumberAnimation { property:"x"; to:Units.dp(40); duration:Motion.duration(Motion.durationShort4); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
                    NumberAnimation { property:"opacity"; to:0; duration:Motion.duration(Motion.durationShort4); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
                }
            }
            displaced:Transition {
                NumberAnimation { property:"y"; duration:Motion.duration(Motion.durationMedium2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
            }
        }
    }
}
