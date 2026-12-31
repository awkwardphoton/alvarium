import QtQuick
import "../.."
import "../../components" as UI

// A bus stop's letter in a filled circle, like the flag on the stop; a bus for
// stops without one.
Rectangle {
    property string letter: ""
    implicitWidth: Units.dp(32)
    implicitHeight: Units.dp(32)
    radius: width / 2
    color: UI.Theme.primary
    UI.TypeText {
        anchors.centerIn: parent
        visible: parent.letter !== ""
        text: parent.letter
        typescale: parent.letter.length > 1 ? Typography.emphasized.label.medium : Typography.emphasized.title.small
        color: UI.Theme.onPrimary
    }
    UI.MaterialIcon {
        anchors.centerIn: parent
        visible: parent.letter === ""
        icon: "directions_bus"
        iconSize: Units.dp(18)
        color: UI.Theme.onPrimary
    }
}
