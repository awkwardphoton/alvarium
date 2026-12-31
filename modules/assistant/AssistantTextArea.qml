import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A labelled, outlined field for longer text, such as a character card's
// description. It grows with its text up to `maximumHeight`, then scrolls.
ColumnLayout {
    id: root
    property alias text: area.text
    property string label: ""
    property string supportingText: ""
    property string placeholderText: ""
    property real maximumHeight: Units.dp(240)
    property real minimumHeight: Units.dp(56)
    spacing: Spacing.space50

    UI.TypeText {
        text: root.label
        typescale: Typography.label.large
        color: area.activeFocus ? Colors.primary : Colors.onSurfaceVariant
    }
    Controls.ScrollView {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(root.minimumHeight, Math.min(root.maximumHeight, area.implicitHeight))
        Controls.TextArea {
            id: area
            wrapMode: TextEdit.Wrap
            placeholderText: root.placeholderText
            color: Colors.onSurface
            placeholderTextColor: Colors.onSurfaceVariant
            font: Typography.body.large.font
            selectionColor: Colors.primary
            selectedTextColor: Colors.onPrimary
            padding: Units.dp(12)
            Accessible.name: root.label
            background: Rectangle {
                radius: Units.md.sys.shape.corner.extraSmall
                color: "transparent"
                border.width: area.activeFocus ? Units.dp(2) : Units.dp(1)
                border.color: area.activeFocus ? Colors.primary : Colors.outline
            }
        }
    }
    UI.TypeText {
        Layout.fillWidth: true
        visible: root.supportingText.length > 0
        text: root.supportingText
        typescale: Typography.body.small
        color: Colors.onSurfaceVariant
        wrapMode: Text.WordWrap
    }
}
