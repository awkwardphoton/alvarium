import QtQuick
import "../.."
Rectangle {
    id:root
    property bool hovered:false
    property bool pressed:false
    property bool focused:false
    property bool selected:false
    property real stateOpacity:pressed ? StateLayer.pressed : hovered ? StateLayer.hovered : focused ? StateLayer.focused:0
    radius:height/2
    color:selected ? Colors.primaryContainer:Colors.surfaceContainerLow
    Behavior on color {
        enabled:!Motion.reducedMotion
        ColorAnimation {duration:Motion.duration(Motion.durationShort4);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingStandard}
    }
    Behavior on stateOpacity {
        enabled:!Motion.reducedMotion
        NumberAnimation {duration:Motion.duration(Motion.durationShort4);easing.type:Easing.BezierSpline;easing.bezierCurve:Motion.easingStandard}
    }
    Rectangle {anchors.fill:parent;radius:parent.radius;color:Colors.onSurface;opacity:root.stateOpacity}
}
