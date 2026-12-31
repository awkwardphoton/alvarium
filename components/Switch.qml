import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.Switch {
    // Alvarium's switch-on and switch-off sounds, unless turned off in Settings.
    onToggled: SystemSounds.toggled(checked)
    id: control
    // Optional [off, on] Material Symbols names; cross/tick are convenient aliases.
    property var icons: []
    readonly property string thumbIcon: {
        const name = icons[checked ? 1 : 0] || "";
        return name === "cross" ? "close" : name === "tick" ? "check" : name;
    }
    readonly property real thumbSize: Units.dp(down ? 28 : checked || thumbIcon.length > 0 ? 24 : 16)
    implicitWidth: Math.max(Units.dp(52),implicitContentWidth+leftPadding+rightPadding)
    implicitHeight: Units.dp(48)
    padding: 0
    leftPadding: text.length && !mirrored ? Units.dp(68) : 0
    rightPadding: text.length && mirrored ? Units.dp(68) : 0
    hoverEnabled: true
    font: Typography.label.large.font
    background: null
    contentItem: Text { text:control.text; font:control.font; color:Theme.onSurface; verticalAlignment:Text.AlignVCenter; opacity:control.enabled ? 1 : 0.38 }
    indicator: Rectangle {
        objectName: "switchTrack"
        x:control.mirrored ? control.width-width : 0
        y:(control.height-height)/2
        width: Units.dp(52)
        height: Units.dp(32)
        radius: height / 2
        color: control.enabled ? (control.checked ? Theme.primary : Theme.surfaceContainerHighest) : Qt.rgba(Theme.onSurface.r,Theme.onSurface.g,Theme.onSurface.b,0.12)
        border.width: control.checked ? 0 : Units.dp(2)
        border.color: control.enabled ? Theme.outline : Qt.rgba(Theme.onSurface.r,Theme.onSurface.g,Theme.onSurface.b,0.12)
        Behavior on color {
            enabled: !Motion.reducedMotion
            ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        FocusRing { targetRadius: parent.radius; shown: control.visualFocus }
        Item {
            id: thumbPosition
            property real centerX: Units.dp(16) + Units.dp(20) * control.visualPosition
            x: centerX
            y: parent.height / 2
            Behavior on centerX {
                enabled: !Motion.reducedMotion && (!control.down)
                NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
            Rectangle { anchors.centerIn:parent; width:Units.dp(40); height:width; radius:width/2; color:control.checked ? Theme.primary : Theme.onSurface; opacity:StateLayer.opacityFor(control.enabled, control.down, control.visualFocus, control.hovered) }
            Rectangle {
                objectName: "switchThumb"
                anchors.centerIn: parent
                width: control.thumbSize
                height: width
                radius: width / 2
                color: control.enabled ? (control.checked ? Theme.onPrimary : Theme.outline) : Qt.rgba(Theme.onSurface.r,Theme.onSurface.g,Theme.onSurface.b,0.38)
                Behavior on width {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
                Behavior on color {
                    enabled: !Motion.reducedMotion
                    ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
                }
                MaterialIcon {
                    objectName: "switchIcon"
                    anchors.centerIn: parent
                    icon: control.thumbIcon
                    iconSize: Units.dp(16)
                    color: control.enabled ? (control.checked ? Theme.primary : Theme.surfaceContainerHighest) : Qt.rgba(Theme.onSurface.r,Theme.onSurface.g,Theme.onSurface.b,0.12)
                    visible: control.thumbIcon.length > 0
                }
            }
        }
    }
}
