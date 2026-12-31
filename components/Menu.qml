import QtQuick
import QtQuick.Controls as Controls
import ".."
import "../modules/bar" as Bar

Controls.Menu {
    id: root
    property string variant: "expressive" // expressive, baseline
    property bool vibrant: false
    property string layout: "standard" // standard, grouped
    readonly property color containerColor: variant === "baseline" ? Theme.surfaceContainer : vibrant ? Theme.tertiaryContainer : Theme.surfaceContainerLow
    readonly property bool submenuOpen: {
        for (let i = 0; i < count; ++i) {
            const item = itemAt(i);
            if (item && item.subMenu && item.subMenu.visible) return true;
        }
        return false;
    }
    readonly property real containerRadius: Units.dp(variant === "baseline" ? 4 : submenuOpen ? 8 : 12)
    width: Units.dp(280)
    padding: Units.dp(variant === "baseline" ? 8 : 2)
    leftPadding:variant === "baseline" ? 0 : padding
    rightPadding:leftPadding
    spacing: 0
    modal: false
    popupType: Controls.Popup.Item
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    font: Typography.label.large.font
    background: Rectangle {
        radius: root.containerRadius
        color: root.layout === "grouped" ? "transparent" : root.containerColor
        Behavior on radius {
            enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: ElevationStyle.floatingSurfaceLevel; visible: root.layout !== "grouped" }
    }
    delegate: MenuItem {}
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
    }
}
