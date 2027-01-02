import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// Settings › System update › Experimental features: the parts of this
// release that are switched off until you try them. The list comes from
// experimental/features.json; see docs/EXPERIMENTAL-FEATURES.md.
ColumnLayout {
    id: root
    spacing: Units.dp(16)
    readonly property var features: ExperimentalFeatures.features

    UI.TypeText {
        Layout.topMargin: Units.dp(8)
        text: "Experimental features"
        typescale: Typography.title.small
        color: UI.Theme.primary
    }
    SettingsSection {
        objectName: "experimentalSection"
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: Units.dp(12)
            UI.MaterialIcon {
                Layout.alignment: Qt.AlignTop
                icon: "science"
                iconSize: Units.dp(20)
                color: UI.Theme.onSurfaceVariant
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: "These are still being tried out. They may change, break or disappear in a later release, and they're off until you turn them on."
                typescale: Typography.body.medium
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
        UpdateReveal {
            objectName: "experimentalNone"
            shown: root.features.length === 0
            UI.TypeText {
                Layout.fillWidth: true
                text: "None in this release"
                typescale: Typography.body.large
                color: UI.Theme.onSurface
            }
        }
        Repeater {
            model: root.features
            delegate: ExperimentalFeatureRow {
                required property var modelData
                Layout.fillWidth: true
                feature: modelData
            }
        }
    }
}
