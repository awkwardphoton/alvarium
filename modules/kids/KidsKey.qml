import QtQuick
import "../.."
import "../../components" as UI

// One key on the parent gate's number pad: a digit or a symbol.
Item {
    id: root
    property string label: ""
    property string symbol: ""
    property bool focused: false
    property color color: "#EEF0F8"
    property color foreground: KidsStyle.ink
    signal clicked()
    implicitWidth: Units.dp(84)
    implicitHeight: Units.dp(72)
    Accessible.role: Accessible.Button
    Accessible.name: label || symbol
    Accessible.onPressAction: clicked()

    Rectangle {
        id: face
        anchors.fill: parent
        radius: Units.dp(24)
        color: root.color
        scale: tap.pressed ? 0.9 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        Text {
            visible: root.label.length > 0
            anchors.centerIn: parent
            text: root.label
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(30)
            font.weight: Font.DemiBold
            color: root.foreground
        }
        UI.MaterialIcon {
            visible: root.symbol.length > 0
            anchors.centerIn: parent
            icon: root.symbol
            iconSize: Units.dp(32)
            fill: 1
            color: root.foreground
        }
        KidsFocusRing { shown: root.focused; itemRadius: face.radius; gap: Units.dp(3) }
    }
    // Keeps the click from reaching the gate's backdrop, which closes it.
    MouseArea { id: tap; anchors.fill: parent; onClicked: root.clicked() }
}
