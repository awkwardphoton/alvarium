import QtQuick
import "../.."
import "../../components" as UI

// A filter pill above a page's grid. Selected, it fills with the page colour.
Item {
    id: root
    property string label: ""
    property string symbol: ""
    property color accent: KidsStyle.pages[1].color
    property color soft: KidsStyle.pages[1].soft
    property bool selected: false
    property bool focused: false
    signal clicked()
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    implicitWidth: content.implicitWidth + Units.dp(40)
    implicitHeight: Units.dp(64)
    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Accessible.checked: selected
    Accessible.onPressAction: clicked()

    Rectangle {
        id: pill
        anchors.fill: parent
        radius: height / 2
        color: root.selected ? root.accent : root.soft
        scale: tap.pressed ? 0.92 : root.focused ? 1.06 : 1
        Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        Row {
            id: content
            anchors.centerIn: parent
            spacing: Units.dp(10)
            Rectangle {
                width: Units.dp(40); height: width; radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: root.selected ? "#33FFFFFF" : root.accent
                UI.MaterialIcon { anchors.centerIn: parent; icon: root.symbol; iconSize: Units.dp(24); fill: 1; color: "white" }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.label
                font.family: KidsStyle.family
                font.pixelSize: Units.dp(20)
                font.weight: Font.DemiBold
                color: root.selected ? "white" : KidsStyle.ink
                Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            }
        }
        KidsFocusRing { shown: root.focused; itemRadius: pill.radius; gap: Units.dp(3) }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: root.clicked() }
}
