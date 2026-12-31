import QtQuick
import "../.."
import "../../components" as UI

// A round white button with one symbol, for corners of the screen.
Item {
    id: root
    property string symbol: ""
    property string accessibleName: symbol
    property bool focused: false
    property color background: KidsStyle.card
    property color foreground: KidsStyle.night
    property real size: Units.dp(64)
    signal clicked()
    implicitWidth: size
    implicitHeight: size
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.onPressAction: clicked()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.background
        scale: tap.pressed ? 0.88 : tap.containsMouse ? 1.06 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        UI.MaterialIcon {
            anchors.centerIn: parent
            icon: root.symbol
            iconSize: Math.round(root.size * 0.5)
            fill: 1
            color: root.foreground
        }
        KidsFocusRing { shown: root.focused; itemRadius: width / 2 }
    }
    // A MouseArea rather than a TapHandler: it keeps the click, so a
    // backdrop's own tap action underneath doesn't fire as well.
    MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
