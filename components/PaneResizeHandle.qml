import QtQuick
import ".."

Item {
    id:root
    property real value: Units.dp(360)
    property real minimumValue: Units.dp(240)
    property real maximumValue: Units.dp(600)
    property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    property real startValue:0
    property bool moved:false
    // Focus taken by dragging is not keyboard focus, so it shows no ring.
    property bool pointerFocus:false
    onActiveFocusChanged:if(!activeFocus) pointerFocus=false
    readonly property bool dragging: drag.active
    signal resizeRequested(real value)
    signal toggleRequested()
    function resizeTo(next) { resizeRequested(Math.max(minimumValue,Math.min(maximumValue,next))); }
    implicitWidth: Units.dp(48)
    activeFocusOnTab:true
    Accessible.role:Accessible.Slider
    Accessible.name:"Resize panes; activate to collapse or expand"
    Accessible.onIncreaseAction:resizeTo(value+Units.dp(16))
    Accessible.onDecreaseAction:resizeTo(value-Units.dp(16))
    Accessible.onPressAction:toggleRequested()
    Keys.onPressed:event=> {
        if(event.key===Qt.Key_Left || event.key===Qt.Key_Right) { resizeTo(value+Units.dp(16)*(event.key===Qt.Key_Right?1:-1)*(mirrored?-1:1));event.accepted=true; }
        else if(event.key===Qt.Key_Home) { resizeTo(minimumValue);event.accepted=true; }
        else if(event.key===Qt.Key_End) { resizeTo(maximumValue);event.accepted=true; }
        else if(event.key===Qt.Key_Return || event.key===Qt.Key_Space) { toggleRequested();event.accepted=true; }
    }
    Rectangle {
        anchors.centerIn:parent;width:Units.dp(4);height:Math.min(parent.height,Units.dp(48));radius:width/2
        color:root.activeFocus || drag.active ? Theme.primary : Theme.outlineVariant
        FocusRing {targetRadius:parent.radius;shown:root.activeFocus && !root.pointerFocus}
    }
    HoverHandler { cursorShape:Qt.SplitHCursor }
    TapHandler { onTapped:root.toggleRequested() }
    DragHandler {
        id:drag;target:null;yAxis.enabled:false
        onActiveChanged: {
            if(active) { root.startValue=root.value;root.pointerFocus=true;root.forceActiveFocus(); }
            else {
                for(const snap of [Units.dp(360),Units.dp(412)])
                    if(Math.abs(root.value-snap)<Units.dp(16)) { root.resizeTo(snap);break; }
            }
        }
        onActiveTranslationChanged:if(active) root.resizeTo(root.startValue+activeTranslation.x*(root.mirrored?-1:1))
    }
}
