import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// Picks one token by name from a group, such as a timbre or a level.
ColumnLayout {
    id: root
    property string label: ""
    property var options: []
    property string current: ""
    // Extra text after each option, by name, such as "40 ms".
    property var details: ({})
    signal chosen(string name)
    spacing: Units.dp(6)

    UI.TypeText { text: root.label; typescale: Typography.title.small; color: UI.Theme.onSurfaceVariant }
    Flow {
        Layout.fillWidth: true
        // Wraps to the width it's given rather than asking for one row's worth.
        Layout.preferredWidth: 0
        spacing: Units.dp(8)
        Repeater {
            model: root.options
            delegate: UI.Chip {
                required property string modelData
                objectName: "choice-" + root.label + "-" + modelData
                variant: "filter"
                checkable: false
                checked: root.current === modelData
                text: modelData + (root.details[modelData] !== undefined ? " · " + root.details[modelData] : "")
                onClicked: root.chosen(modelData)
            }
        }
    }
}
