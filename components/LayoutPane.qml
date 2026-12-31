import QtQuick
import ".."

Rectangle {
    id: root
    property real padding: Spacing.space200
    property real maximumContentWidth: Infinity
    property bool contained: true
    property string accessibleName: ""
    default property alias content: host.data
    readonly property alias contentItem: host
    color: contained ? Theme.surfaceContainerLow : "transparent"
    radius: contained ? Units.md.sys.shape.corner.large : 0
    Accessible.role: Accessible.Pane
    Accessible.name: accessibleName
    FocusScope {
        id:host
        x:(root.width-width)/2; y:root.padding
        width:Math.max(0,Math.min(root.maximumContentWidth,root.width-2*root.padding))
        height:Math.max(0,root.height-2*root.padding)
    }
}
