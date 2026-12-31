import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A part of Settings › System update that fades and grows in when `shown`,
// and collapses out of the layout once hidden.
UI.Reveal {
    id: root
    default property alias content: holder.data
    property alias spacing: holder.spacing
    Layout.fillWidth: true
    Layout.preferredHeight: shown ? holder.implicitHeight : 0
    implicitHeight: holder.implicitHeight
    hiddenScale: 0.98
    Behavior on Layout.preferredHeight {
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
    ColumnLayout {
        id: holder
        width: root.width
        spacing: Units.dp(8)
    }
}
