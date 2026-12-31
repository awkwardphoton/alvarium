import QtQuick
import QtQuick.Controls as Controls
import ".."
import "../modules/bar" as Bar

Controls.Popup {
    id: root
    property alias destinations: rail.destinations
    property alias currentIndex: rail.currentIndex
    property alias header: rail.header
    property alias footer: rail.footer
    property bool closeOnActivation: true
    property real expandedWidth: Units.dp(280)
    signal activated(int index, var destination)
    parent: Controls.Overlay.overlay
    x: Qt.application.layoutDirection === Qt.RightToLeft && parent ? parent.width - width : 0
    y: 0
    width: parent ? Math.min(parent.width, Math.max(Units.dp(220), Math.min(Units.dp(360), expandedWidth))) : Units.dp(280)
    height: parent ? parent.height : implicitHeight
    padding: 0
    modal: true
    dim: true
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    background: Rectangle {
        radius: Units.md.sys.shape.corner.large
        color: Theme.surfaceContainer
        Bar.SurfaceElevation { anchors.fill: parent; z: -1; level: 2; radius: Units.md.sys.shape.corner.large }
    }
    contentItem: NavigationRail {
        id: rail
        variant: "expanded"
        containerColor: "transparent"
        headerSpacing: Units.dp(40)
        header: AppBarIconButton {
            symbol: "menu_open"
            accessibleName: "Close navigation"
            onClicked: root.close()
        }
        onActivated: (index, destination) => {
            root.activated(index, destination);
            if (root.closeOnActivation) root.close();
        }
    }
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
            NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
    }
    Controls.Overlay.modal: Rectangle { color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32) }
}
