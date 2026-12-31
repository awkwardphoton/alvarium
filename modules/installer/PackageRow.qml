import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One package: installed, or a checkbox to install it.
RowLayout {
    id: root
    property var item
    property bool checked: false
    property bool canInstall: true
    signal toggled(bool checked)
    Layout.fillWidth: true
    spacing: Units.dp(4)

    Item {
        Layout.preferredWidth: Units.dp(48)
        Layout.preferredHeight: Units.dp(48)
        UI.MaterialIcon {
            anchors.centerIn: parent
            visible: root.item.installed
            icon: "check_circle"
            fill: 1
            color: UI.Theme.primary
        }
        UI.Checkbox {
            anchors.centerIn: parent
            visible: !root.item.installed
            enabled: root.canInstall
            checked: root.checked
            Accessible.name: "Install " + root.item.name
            onClicked: root.toggled(checked)
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        UI.TypeText { text: root.item.name; typescale: Typography.title.small }
        UI.TypeText {
            Layout.fillWidth: true
            text: root.item.purpose
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            elide: Text.ElideRight
        }
    }
    UI.TypeText {
        text: root.item.installed ? "Installed" : root.checked ? "Will install" : "Missing"
        typescale: Typography.label.large
        color: root.item.installed ? UI.Theme.onSurfaceVariant : root.item.group === "core" && !root.checked ? UI.Theme.error : UI.Theme.primary
    }
}
