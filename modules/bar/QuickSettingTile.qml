import QtQuick
import "../../components" as UI
import QtQuick.Controls
import QtQuick.Layouts
import "../.."

Button {
    id: root
    property string symbol: ""
    property string subtitle: ""
    property bool selected: false
    implicitHeight: Units.dp(62)
    padding: Spacing.space125
    opacity: enabled ? 1 : 0.45
    background: Rectangle {
        radius: Units.md.sys.shape.corner.large
        color: root.selected ? Colors.primary : root.hovered ? Colors.surface : Colors.secondaryContainer
    }
    contentItem: RowLayout {
        spacing: Spacing.space125
        UI.MaterialIcon {
            icon: root.symbol
            iconSize: Units.dp(22)
            color: root.selected ? Colors.onPrimary : Colors.onSecondaryContainer
        }
        ColumnLayout {
            spacing: Spacing.space25
            Layout.fillWidth: true
            UI.TypeText {
                text: root.text
                typescale: Typography.emphasized.label.large
                color: root.selected ? Colors.onPrimary : Colors.onSurface
            }
            UI.TypeText {
                visible: text.length > 0
                text: root.subtitle
                typescale: Typography.label.small
                color: root.selected ? Colors.onPrimary : Colors.onSurfaceVariant
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }
}
