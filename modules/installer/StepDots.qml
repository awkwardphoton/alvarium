pragma ComponentBehavior: Bound
import QtQuick
import "../.."
import "../../components" as UI

// How far along the installer is: a dot per step, the current one a longer pill.
Row {
    id: root
    property int count: 0
    property int current: 0
    property string label: ""
    spacing: Units.dp(6)
    Accessible.role: Accessible.ProgressBar
    Accessible.name: "Step " + (current + 1) + " of " + count + (label ? ": " + label : "")

    Repeater {
        model: root.count
        Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            width: index === root.current ? Units.dp(28) : Units.dp(8)
            height: Units.dp(8)
            radius: height / 2
            color: index <= root.current ? UI.Theme.primary : UI.Theme.surfaceContainerHighest
            Behavior on width { NumberAnimation { duration: Motion.durationMedium4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
            Behavior on color { ColorAnimation { duration: Motion.durationMedium2; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
        }
    }
}
