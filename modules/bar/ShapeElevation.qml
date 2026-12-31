pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import "../.."

Item {
    id: root
    required property Item sourceItem
    property real level: 1
    Repeater {
        model: [true, false]
        delegate: MultiEffect {
            required property bool modelData
            readonly property var shadow: ElevationStyle.shadow(root.level, modelData)
            anchors.fill: parent
            source: root.sourceItem
            // The black source silhouette is covered by the actual icon shape.
            // The shadow follows that silhouette during shape morphing.
            colorization: 1
            colorizationColor: ElevationStyle.shadowColor
            shadowEnabled: root.level > 0
            shadowColor: ElevationStyle.shadowColor
            // Fade the entire effect, including its source silhouette, so its
            // antialiased edge cannot leave an opaque black rim around the icon.
            opacity: shadow.opacity * ElevationStyle.shelfShadowStrength
            shadowOpacity: 1
            shadowVerticalOffset: 0.25 * Units.scale
            // shadowBlur=0 still uses blurMax's minimum kernel. Keep the
            // kernel itself tiny rather than only lowering its blend amount.
            blurMax: 1
            shadowBlur: 0
            shadowScale: 1
            autoPaddingEnabled: true
        }
    }
}
