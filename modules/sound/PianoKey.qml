import QtQuick
import "../.."
import "../../components" as UI

// One key of PianoKeys: filled when its note is in the sound, numbered by order.
Rectangle {
    id: root
    property string note: ""
    property bool black: false
    property bool playable: true
    // Its place among the sound's notes, or -1.
    property int position: -1
    signal pressed()
    readonly property bool used: position >= 0
    objectName: "pianoKey-" + note
    radius: Units.dp(6)
    color: used ? UI.Theme.primary
        : black ? (playable ? UI.Theme.inverseSurface : Qt.rgba(UI.Theme.inverseSurface.r, UI.Theme.inverseSurface.g, UI.Theme.inverseSurface.b, 0.35))
        : (playable ? UI.Theme.surfaceContainerLowest : UI.Theme.surfaceContainerHigh)
    border.width: black || used ? 0 : 1
    border.color: UI.Theme.outlineVariant
    z: black ? 1 : 0
    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
    Accessible.role: Accessible.CheckBox
    Accessible.name: note + (playable ? "" : ", not in the key")
    Accessible.checked: used
    Accessible.onPressAction: if (playable) root.pressed()

    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial
    scale: area.pressed ? 0.95 : 1
    transformOrigin: Item.Top
    Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }

    Column {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Units.dp(6) }
        spacing: Units.dp(2)
        UI.TypeText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.used
            text: root.position + 1
            typescale: Typography.emphasized.label.large
            color: UI.Theme.onPrimary
        }
        UI.TypeText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !root.black && root.note.startsWith("C")
            text: root.note
            typescale: Typography.label.small
            color: root.used ? UI.Theme.onPrimary : UI.Theme.onSurfaceVariant
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.playable
        cursorShape: Qt.PointingHandCursor
        onClicked: root.pressed()
    }
}
