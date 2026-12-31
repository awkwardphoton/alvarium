import QtQuick
import "../.."
import "../../components" as UI

// One page in the nav bar. Selected, the picture fills in with the page
// colour, hops up, and the page name appears beneath it.
Item {
    id: root
    property var info: ({})
    property bool selected: false
    property bool focused: false
    signal clicked()
    readonly property var fade: Motion.fallback("fast", "effects", Motion.scheme)
    width: KidsStyle.navItemSize + Units.dp(20)
    height: KidsStyle.navItemSize + Units.dp(22)
    Accessible.role: Accessible.PageTab
    Accessible.name: info.label ?? ""
    Accessible.onPressAction: clicked()

    Item {
        id: body
        anchors.fill: parent
        scale: tap.pressed ? 0.86 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        Rectangle {
            id: bubble
            width: KidsStyle.navItemSize
            height: width
            radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.selected ? -Units.dp(2) : Units.dp(8)
            color: root.selected ? root.info.soft : "transparent"
            Behavior on y {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.7; epsilon: 0.25 }
            }
            Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            UI.MaterialIcon {
                anchors.centerIn: parent
                icon: root.info.symbol ?? ""
                iconSize: Units.dp(46)
                fill: root.selected ? 1 : 0
                weight: root.selected ? 600 : 500
                color: root.selected ? root.info.color : KidsStyle.ink
                Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            }
            KidsFocusRing { shown: root.focused; itemRadius: bubble.radius; gap: Units.dp(3) }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: root.info.label ?? ""
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(17)
            font.weight: Font.DemiBold
            color: root.info.color ?? KidsStyle.ink
            opacity: root.selected ? 1 : 0
            scale: root.selected ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            Behavior on scale {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
            }
        }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: root.clicked() }
}
