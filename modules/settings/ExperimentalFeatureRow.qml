import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One experimental feature in Settings › System update: its switch, and a
// note when it only takes effect after the shell reloads.
ColumnLayout {
    id: root
    property var feature: ({})
    readonly property bool on: ExperimentalFeatures.isOn(feature.id ?? "")
    spacing: 0
    SettingsRow {
        title: root.feature.name ?? ""
        description: root.feature.description ?? ""
        UI.Switch {
            objectName: "experimental-" + (root.feature.id ?? "")
            Accessible.name: root.feature.name ?? ""
            checked: root.on
            onToggled: ExperimentalFeatures.setOn(root.feature.id, checked)
        }
    }
    UpdateReveal {
        objectName: "experimentalReload-" + (root.feature.id ?? "")
        shown: root.feature.reload === true
        UI.TypeText {
            Layout.fillWidth: true
            Layout.topMargin: Units.dp(4)
            text: "Takes effect after the shell reloads (Super+Shift+R)."
            typescale: Typography.body.small
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.Wrap
        }
    }
}
