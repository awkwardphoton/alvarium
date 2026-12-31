import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI

// One person in the users widget: their picture in a circle, or their initial,
// with their name beneath. Someone else's face switches to the login screen.
Item {
    id: root
    property var user: ({})
    property bool current: false
    property real faceSize: Units.dp(72)
    signal clicked()
    implicitWidth: faceSize
    implicitHeight: faceSize + Units.dp(6) + label.implicitHeight
    Accessible.role: current ? Accessible.StaticText : Accessible.Button
    Accessible.name: current ? (user.fullName ?? "") + ", signed in" : "Switch to " + (user.fullName ?? "")
    Accessible.onPressAction: if (!root.current) root.clicked()

    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)

    Item {
        id: face
        width: root.faceSize
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        scale: area.pressed ? 0.94 : 1
        Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: root.current ? UI.Theme.primaryContainer : UI.Theme.surfaceContainerHighest
            UI.TypeText {
                anchors.centerIn: parent
                visible: picture.status !== Image.Ready
                text: (root.user.fullName ?? root.user.name ?? "?").charAt(0).toUpperCase()
                font.pixelSize: root.faceSize * 0.42
                color: root.current ? UI.Theme.onPrimaryContainer : UI.Theme.onSurface
            }
        }
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
            Image {
                id: picture
                objectName: "userPicture"
                anchors.fill: parent
                source: root.user.avatar ? "file://" + root.user.avatar.split("/").map(encodeURIComponent).join("/") : ""
                sourceSize: Qt.size(width * 2, height * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            }
        }
        Rectangle { id: mask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
        // Hover darkens someone else's face a touch, to show it switches.
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: UI.Theme.onSurface
            opacity: !root.current && area.containsMouse ? 0.12 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: !root.current
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
    UI.TypeText {
        id: label
        anchors { top: face.bottom; topMargin: Units.dp(6); horizontalCenter: parent.horizontalCenter }
        width: Math.max(root.width, root.faceSize)
        horizontalAlignment: Text.AlignHCenter
        text: (root.user.fullName ?? "").split(" ")[0]
        typescale: Typography.title.small
        color: UI.Theme.onSurface
        elide: Text.ElideRight
    }
}
