import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// What the assistant remembers about you: lasting facts it saved during
// chats, or that you added. Each can be edited or removed; memory can be
// turned off, which keeps the list but stops using and adding to it.
Controls.ScrollView {
    id: root
    contentWidth: availableWidth
    property int editing: -1

    ColumnLayout {
        width: Math.min(root.availableWidth - Units.dp(48), Units.dp(760))
        x: (root.availableWidth - width) / 2
        spacing: Spacing.space200
        Item { Layout.preferredHeight: Units.dp(8) }
        UI.TypeText { text: "Memory"; typescale: Typography.headline.small; color: Colors.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Lasting things the assistant knows about you, used in every chat and with every character. It saves a fact when you tell it something about yourself or ask it to remember; ask it to forget, or remove one here. It stays on this computer."
            typescale: Typography.body.medium
            color: Colors.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        UI.SettingsRow {
            title: "Use memory"
            description: Assistant.memoryEnabled ? "Remembering and using " + Assistant.memories.length + (Assistant.memories.length === 1 ? " fact" : " facts")
                : "Off: nothing is used or saved"
            UI.Switch {
                objectName: "assistantMemorySwitch"
                checked: Assistant.memoryEnabled
                onToggled: Assistant.memoryEnabled = checked
                Accessible.name: "Use memory"
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space100
            UI.TextField {
                id: addField
                objectName: "assistantMemoryAdd"
                Layout.fillWidth: true
                label: "Add something to remember"
                onAccepted: { Assistant.remember(text); clear(); }
            }
            UI.Button {
                variant: "tonal"
                text: "Add"
                enabled: addField.text.trim().length > 0
                onClicked: { Assistant.remember(addField.text); addField.clear(); }
            }
        }
        Repeater {
            model: Assistant.memories
            delegate: RowLayout {
                id: row
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: Spacing.space100
                UI.MaterialIcon { icon: "bookmark"; iconSize: Units.dp(20); color: AssistStyle.body }
                UI.TypeText {
                    visible: root.editing !== row.index
                    Layout.fillWidth: true
                    text: row.modelData.text
                    typescale: Typography.body.large
                    color: Colors.onSurface
                    wrapMode: Text.WordWrap
                }
                UI.TextField {
                    id: editor
                    visible: root.editing === row.index
                    Layout.fillWidth: true
                    text: row.modelData.text
                    onAccepted: { Assistant.editMemory(row.index, text); root.editing = -1; }
                    onVisibleChanged: if (visible) forceActiveFocus()
                }
                UI.TypeText {
                    visible: root.editing !== row.index
                    text: new Date(row.modelData.time).toLocaleDateString(Qt.locale(), "d MMM")
                    typescale: Typography.body.small
                    color: Colors.onSurfaceVariant
                }
                UI.IconButton {
                    size: 0
                    variant: "standard"
                    symbol: root.editing === row.index ? "check" : "edit"
                    accessibleName: root.editing === row.index ? "Save" : "Edit"
                    onClicked: {
                        if (root.editing === row.index) { Assistant.editMemory(row.index, editor.text); root.editing = -1; }
                        else root.editing = row.index;
                    }
                }
                UI.IconButton {
                    size: 0
                    variant: "standard"
                    symbol: "delete"
                    accessibleName: "Forget this"
                    onClicked: { root.editing = -1; Assistant.removeMemory(row.index); }
                }
            }
        }
        UI.TypeText {
            visible: Assistant.memories.length === 0
            text: "Nothing yet. Tell the assistant about yourself, or add something above."
            typescale: Typography.body.medium
            color: Colors.onSurfaceVariant
        }
        Item { Layout.preferredHeight: Units.dp(24) }
    }
}
