import ".."
import QtQuick
import QtQuick.Controls as Controls

Controls.Drawer {
    id: root

    property alias destinations: drawer.destinations
    property alias currentIndex: drawer.currentIndex
    property alias title: drawer.title

    signal activated(int index, var destination)

    parent: Controls.Overlay.overlay
    width: Math.min(Units.dp(360), parent ? parent.width - Units.dp(56) : Units.dp(360))
    height: parent ? parent.height : Units.dp(600)
    padding: 0
    modal: true
    focus: true
    edge: Qt.LeftEdge
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
    background: null

    Controls.Overlay.modal: Rectangle {
        color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.32)
    }

    contentItem: NavigationDrawer {
        id: drawer

        onActivated: (index, destination) => {
            root.activated(index, destination);
            root.close();
        }
    }

    enter: Transition {
        NumberAnimation {
            duration: Motion.duration(Motion.durationMedium4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedDecelerate
        }

    }

    exit: Transition {
        NumberAnimation {
            duration: Motion.duration(Motion.durationShort4)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingEmphasizedAccelerate
        }

    }

}
