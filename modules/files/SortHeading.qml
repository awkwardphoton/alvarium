import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI

AbstractButton {
    id: root
    required property string label
    required property int field
    property int currentField: -1
    property bool descending: false
    signal sortRequested(int field)
    objectName: "sort-" + label.toLowerCase()
    implicitHeight: Units.dp(44)
    hoverEnabled: true
    Accessible.name: "Sort by " + label
    Accessible.description: currentField === field ? (descending ? "Descending" : "Ascending") : ""
    onClicked: sortRequested(field)
    background: Rectangle {
        radius: Units.md.sys.shape.corner.small
        color: UI.Theme.onSurface
        opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
    }
    contentItem: RowLayout {
        spacing: Spacing.space50
        Label { text: root.label; font: Typography.label.medium.font; color: UI.Theme.onSurfaceVariant; elide: Text.ElideRight }
        UI.MaterialIcon { visible: root.currentField === root.field; icon: root.descending ? "arrow_downward" : "arrow_upward"; iconSize: Units.dp(16); color: UI.Theme.onSurfaceVariant }
        Item { Layout.fillWidth: true }
    }
}
