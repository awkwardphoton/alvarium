import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One device in the battery widget: a track that fills with its charge, its
// icon, its name when there is room, the percentage, and a bolt while charging.
Rectangle {
    id: root
    property var device: ({})
    property bool showName: true
    readonly property real level: Math.max(0, Math.min(1, device.level ?? 0))
    readonly property bool low: level <= 0.15 && !device.charging
    objectName: "batteryTile"
    radius: Math.min(Units.md.sys.shape.corner.large, height / 2)
    color: UI.Theme.surfaceContainerHighest
    clip: true
    Accessible.role: Accessible.StaticText
    Accessible.name: (device.name ?? "") + ", " + Math.round(level * 100) + "%" + (device.charging ? ", charging" : "")

    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)

    // The charge, with a straight edge that springs to each new level.
    Item {
        id: fill
        objectName: "batteryFill"
        width: root.width * root.level
        height: root.height
        clip: true
        Behavior on width { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
        Rectangle {
            width: root.width
            height: root.height
            radius: root.radius
            color: root.low ? UI.Theme.errorContainer : UI.Theme.primaryContainer
            Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        }
    }

    RowLayout {
        anchors { fill: parent; leftMargin: Units.dp(12); rightMargin: Units.dp(root.device.charging ? 8 : 12) }
        spacing: Units.dp(10)
        UI.MaterialIcon {
            icon: root.device.icon ?? "battery_full"
            iconSize: Units.dp(20)
            color: root.low ? UI.Theme.onErrorContainer : UI.Theme.onPrimaryContainer
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.showName
            text: root.device.name ?? ""
            typescale: Typography.body.large
            color: UI.Theme.onSurface
            elide: Text.ElideRight
        }
        Item { Layout.fillWidth: true; visible: !root.showName }
        UI.TypeText {
            text: Math.round(root.level * 100) + "%"
            typescale: Typography.emphasized.label.large
            color: UI.Theme.onSurface
        }
        Rectangle {
            visible: root.device.charging ?? false
            implicitWidth: Units.dp(24); implicitHeight: implicitWidth; radius: width / 2
            color: UI.Theme.primary
            UI.MaterialIcon { anchors.centerIn: parent; icon: "bolt"; fill: 1; iconSize: Units.dp(16); color: UI.Theme.onPrimary }
        }
    }
}
