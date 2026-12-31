import QtQuick
import "../.."
import "../../components" as UI

// Image and rich-content action using the shared button's keyboard semantics.
UI.Button {
    id: control
    variant: "text"
    opacity: enabled ? 1 : StateLayer.disabledContent
    padding: 0
    leftPadding: 0
    rightPadding: 0
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0
    implicitWidth: Math.max(UI.LayoutTokens.minimumTarget, implicitContentWidth)
    implicitHeight: Math.max(UI.LayoutTokens.minimumTarget, implicitContentHeight)
    background: Rectangle { color: "transparent"; radius: Units.md.sys.shape.corner.medium }
    Rectangle {
        anchors.fill: parent
        z: 10
        radius: Units.md.sys.shape.corner.medium
        color: UI.Theme.onSurface
        opacity: StateLayer.opacityFor(control.enabled, control.down, control.visualFocus, control.hovered)
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Units.dp(3)
        z: 11
        radius: Units.md.sys.shape.corner.medium + Units.dp(3)
        color: "transparent"
        border.width: control.visualFocus ? Units.dp(3) : 0
        border.color: UI.Theme.secondary
    }
}
