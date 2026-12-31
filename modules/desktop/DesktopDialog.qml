import QtQuick
import "../.."
import "../../components" as UI
import "../bar" as Bar

// A centred desktop dialog over a scrim. Bind `shown`: the scrim fades and the
// dialog scales in on the spatial spring. Clicking the scrim emits closed().
// Children go inside the dialog's surface.
Item {
    id: root
    property bool shown: false
    property string accessibleName: ""
    property string surfaceName: ""
    property real surfaceWidth: Units.dp(400)
    property real surfaceHeight: Units.dp(400)
    default property alias content: surface.data
    signal closed()
    visible: scrim.opacity > 0 || reveal.visible

    Rectangle {
        id: scrim
        anchors.fill: parent
        color: UI.Theme.scrim
        opacity: root.shown ? 0.32 : 0
        Behavior on opacity {
            NumberAnimation { duration: reveal.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: reveal.fade.curve }
        }
        MouseArea { anchors.fill: parent; enabled: root.shown; onClicked: root.closed() }
    }
    UI.Reveal {
        id: reveal
        anchors.fill: parent
        shown: root.shown
        hiddenScale: 0.92
        Rectangle {
            id: surface
            objectName: root.surfaceName
            anchors.centerIn: parent
            width: Math.min(parent.width - Units.dp(64), root.surfaceWidth)
            height: root.surfaceHeight
            radius: Units.md.sys.shape.corner.extraLarge
            color: UI.Theme.surfaceContainer
            Accessible.role: Accessible.Dialog
            Accessible.name: root.accessibleName
            Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 3 }
            MouseArea { anchors.fill: parent } // Keeps clicks on the dialog from reaching the scrim.
        }
    }
}
