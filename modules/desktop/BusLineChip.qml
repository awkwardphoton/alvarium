import QtQuick
import "../.."
import "../../components" as UI

// A route number on a rounded chip.
Rectangle {
    property string line: ""
    implicitWidth: Math.max(Units.dp(40), label.implicitWidth + Units.dp(16))
    implicitHeight: Units.dp(26)
    radius: Units.md.sys.shape.corner.small
    color: UI.Theme.primaryContainer
    UI.TypeText {
        id: label
        anchors.centerIn: parent
        text: parent.line
        typescale: Typography.emphasized.label.large
        color: UI.Theme.onPrimaryContainer
    }
}
