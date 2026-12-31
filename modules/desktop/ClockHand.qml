import QtQuick
import "../.."

// A rounded clock hand from the centre of its parent, springing to each new
// angle. Length and thickness are fractions of the clock's side.
Rectangle {
    id: root
    property real side: 100
    property real angle: 0
    property real length: 0.3
    property real thickness: 0.07
    width: side * thickness
    height: side * length + width / 2
    radius: width / 2
    x: parent.width / 2 - width / 2
    y: parent.height / 2 - height + width / 2
    antialiasing: true

    readonly property var spring: Motion.md.sys.motion.spring.fast.spatial
    property real turned: angle
    Behavior on turned { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.01 } }
    transform: Rotation { origin.x: root.width / 2; origin.y: root.height - root.width / 2; angle: root.turned % 360 }
}
