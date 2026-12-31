import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: root
    default property alias controls: controlRow.data
    property string title: ""
    property string description: ""
    Accessible.role: Accessible.Grouping
    Accessible.name: title
    Accessible.description: description
    Layout.fillWidth: true
    spacing: Spacing.space300
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Spacing.space50
        TypeText {
            Layout.fillWidth: true
            text: root.title
            color: Theme.onSurface
            typescale: Typography.title.medium
            wrapMode: Text.WordWrap
        }
        TypeText {
            Layout.fillWidth: true
            visible: root.description.length > 0
            text: root.description
            color: Theme.onSurfaceVariant
            typescale: Typography.body.small
            wrapMode: Text.WordWrap
        }
    }
    RowLayout { id: controlRow; spacing: Theme.smallGap }
}
