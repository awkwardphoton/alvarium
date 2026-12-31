import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A checkbox with a title and a line of explanation; the whole row toggles it.
RowLayout {
    id: root
    property string title: ""
    property string description: ""
    property alias checked: box.checked
    signal toggled(bool checked)
    Layout.fillWidth: true
    spacing: Units.dp(4)
    opacity: enabled ? 1 : 0.5
    Accessible.role: Accessible.CheckBox
    Accessible.name: title
    Accessible.checked: checked

    UI.Checkbox {
        id: box
        Layout.alignment: Qt.AlignTop
        onClicked: root.toggled(checked)
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.topMargin: Units.dp(12)
        spacing: Units.dp(2)
        UI.TypeText {
            Layout.fillWidth: true
            text: root.title
            typescale: Typography.body.large
            wrapMode: Text.Wrap
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.description.length > 0
            text: root.description
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
        TapHandler { onTapped: if (root.enabled) { box.toggle(); root.toggled(box.checked); } }
    }
}
