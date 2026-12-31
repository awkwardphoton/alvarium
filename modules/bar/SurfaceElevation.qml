pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import "../.."

Item {
    id: root
    property real level: 1
    property real radius: 0
    Repeater {
        model: [true, false]
        delegate: RectangularShadow {
            required property bool modelData
            readonly property var shadow: ElevationStyle.shadow(root.level, modelData)
            anchors.fill: parent
            radius: root.radius
            blur: shadow.blur
            spread: shadow.spread
            offset: Qt.vector2d(0, shadow.y)
            color: ElevationStyle.shadowColor
            opacity: shadow.opacity
        }
    }
}
