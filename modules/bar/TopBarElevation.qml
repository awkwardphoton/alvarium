import QtQuick
import QtQuick.Effects
import "../.."

// Layer effect: reuse the shelf's silhouette shadows beneath the source.
Item {
    id: root
    property Item source
    ShapeElevation {
        anchors.fill: parent
        sourceItem: root.source
        level: ElevationStyle.shelfIconLevel
    }
    MultiEffect {
        anchors.fill: parent
        source: root.source
        autoPaddingEnabled: true
    }
}
