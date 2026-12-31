import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A radio button with a title and explanation; the whole row selects it.
RowLayout {
    id: root
    property string title: ""
    property string description: ""
    property alias checked: radio.checked
    signal chosen()
    Layout.fillWidth: true
    spacing: Units.dp(4)
    Accessible.role: Accessible.RadioButton
    Accessible.name: title
    Accessible.checked: checked

    UI.RadioButton {
        id: radio
        Layout.alignment: Qt.AlignTop
        autoExclusive: false
        onClicked: root.chosen()
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.topMargin: Units.dp(12)
        spacing: Units.dp(2)
        UI.TypeText { Layout.fillWidth: true; text: root.title; typescale: Typography.body.large; wrapMode: Text.Wrap }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.description.length > 0
            text: root.description
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
        TapHandler { onTapped: root.chosen() }
    }
}
