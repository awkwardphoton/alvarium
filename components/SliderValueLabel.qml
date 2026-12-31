import QtQuick
import ".."

Rectangle {
    id: root
    property real value: 0
    property bool shown: false
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0
    visible: shown || opacity > 0
    transformOrigin: Item.Bottom
    Behavior on scale {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationShort3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.shown ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
        }
    }
    Behavior on opacity {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationShort3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.shown ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
        }
    }
    width: Math.max(Units.dp(48), valueText.implicitWidth + Units.dp(32))
    height: Math.max(Units.dp(44), valueText.implicitHeight + Units.dp(24))
    radius: height / 2
    color: Theme.inverseSurface
    Text {
        id: valueText
        anchors.centerIn: parent
        text: String(Math.round(root.value * 100) / 100)
        font: Typography.md.sys.typescale["label-medium"].font
        color: Theme.inverseOnSurface
    }
}
