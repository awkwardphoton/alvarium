import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../.."
import "../../components" as UI

// Character cards the assistant can talk as, from the folders listed at the
// bottom (SillyTavern's JSON and PNG cards work). Pick one to edit it; Save
// writes the card file back, keeping a backup of the original the first time.
Item {
    id: root
    signal chatRequested(string id)
    property string selected: ""
    readonly property var card: Assistant.characterById(selected)
    // The editor's working copy; empty id is a new card.
    property var draft: null
    property string status: ""
    readonly property var fields: [
        {key: "name", label: "Name", lines: 1},
        {key: "description", label: "Description", lines: 6, hint: "Who they are: appearance, background, what they know."},
        {key: "personality", label: "Personality", lines: 2},
        {key: "scenario", label: "Scenario", lines: 3, hint: "The situation you're talking in."},
        {key: "firstMessage", label: "First message", lines: 3, hint: "How they greet you when a chat starts. {{user}} is your name, {{char}} theirs."},
        {key: "examples", label: "Example messages", lines: 5, hint: "Sample lines in their voice, separated by <START>."},
        {key: "systemPrompt", label: "System prompt", lines: 4, hint: "Replaces Alvarium's role-play instructions. Leave empty to use them."},
        {key: "postHistory", label: "Reminder after the chat", lines: 2, hint: "Sent after the conversation each time, to keep them on track."}
    ]

    function edit(id) {
        selected = id;
        const source = Assistant.characterById(id);
        draft = source ? Object.assign({}, source) : {id: "", name: "", description: "", personality: "", scenario: "", firstMessage: "", examples: "", systemPrompt: "", postHistory: ""};
        status = "";
    }
    function save() {
        status = "Saving…";
        const fields = {id: draft.id};
        for (const field of fields_) fields[field.key] = draft[field.key] || "";
        Assistant.saveCharacter(fields, path => {
            status = path ? "Saved" : "Couldn't save this card.";
            if (path) Qt.callLater(() => edit(path));
        });
    }
    readonly property var fields_: fields

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // The cards.
        ColumnLayout {
            Layout.preferredWidth: Units.dp(300)
            Layout.fillHeight: true
            Layout.margins: Units.dp(16)
            spacing: Spacing.space100
            RowLayout {
                Layout.fillWidth: true
                UI.TypeText { Layout.fillWidth: true; text: "Characters"; typescale: Typography.headline.small; color: Colors.onSurface }
                UI.IconButton { size: 1; variant: "standard"; symbol: "refresh"; accessibleName: "Reload cards"; onClicked: Assistant.reloadCharacters() }
            }
            UI.Button {
                objectName: "assistantNewCharacter"
                Layout.fillWidth: true
                variant: "tonal"
                symbol: "person_add"
                text: "New character"
                onClicked: root.edit("")
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Units.dp(4)
                model: Assistant.characters
                delegate: Controls.AbstractButton {
                    id: cardRow
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: Units.dp(64)
                    hoverEnabled: true
                    onClicked: root.edit(modelData.id)
                    Accessible.name: modelData.name
                    background: Rectangle {
                        radius: Units.md.sys.shape.corner.large
                        color: root.selected === cardRow.modelData.id ? Colors.secondaryContainer : "transparent"
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Colors.onSurface
                            opacity: StateLayer.opacityFor(cardRow.enabled, cardRow.down, cardRow.visualFocus, cardRow.hovered)
                        }
                    }
                    contentItem: RowLayout {
                        spacing: Spacing.space150
                        AssistantAvatar {
                            Layout.leftMargin: Units.dp(8)
                            size: Units.dp(44)
                            name: cardRow.modelData.name
                            source: cardRow.modelData.avatar || ""
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            UI.TypeText { Layout.fillWidth: true; text: cardRow.modelData.name; typescale: Typography.label.large; color: Colors.onSurface; elide: Text.ElideRight }
                            UI.TypeText {
                                Layout.fillWidth: true
                                text: (cardRow.modelData.id === Assistant.defaultCharacter ? "Default · " : "") + (cardRow.modelData.personality || cardRow.modelData.description).replace(/\s+/g, " ")
                                typescale: Typography.body.small
                                color: Colors.onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
            UI.TypeText {
                visible: Assistant.characters.length === 0
                Layout.fillWidth: true
                text: "No cards found in the folders below."
                typescale: Typography.body.medium
                color: Colors.onSurfaceVariant
                wrapMode: Text.WordWrap
            }
            UI.Divider { Layout.fillWidth: true }
            UI.TypeText { text: "Card folders"; typescale: Typography.label.large; color: Colors.onSurfaceVariant }
            Repeater {
                model: Assistant.characterFolders
                delegate: RowLayout {
                    id: folderRow
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    UI.TypeText { Layout.fillWidth: true; text: folderRow.modelData.replace(/^\/home\/[^/]+/, "~"); typescale: Typography.body.small; color: Colors.onSurface; elide: Text.ElideMiddle }
                    UI.IconButton {
                        size: 0
                        variant: "standard"
                        symbol: "close"
                        enabled: Assistant.characterFolders.length > 1
                        accessibleName: "Stop reading this folder"
                        onClicked: Assistant.characterFolders = Assistant.characterFolders.filter((folder, position) => position !== folderRow.index)
                    }
                }
            }
            UI.TextField {
                objectName: "assistantAddFolder"
                Layout.fillWidth: true
                label: "Add a folder"
                onAccepted: {
                    const folder = text.trim().replace(/^~/, Quickshell.env("HOME"));
                    if (folder.length && !Assistant.characterFolders.includes(folder)) Assistant.characterFolders = Assistant.characterFolders.concat([folder]);
                    clear();
                }
            }
        }

        UI.Divider { Layout.fillHeight: true; Layout.preferredWidth: Units.dp(1) }

        // The editor.
        Controls.ScrollView {
            id: editorScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            ColumnLayout {
                visible: root.draft !== null
                width: Math.min(editorScroll.availableWidth - Units.dp(48), Units.dp(720))
                x: (editorScroll.availableWidth - width) / 2
                spacing: Spacing.space200
                Item { Layout.preferredHeight: Units.dp(8) }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Spacing.space200
                    AssistantAvatar {
                        size: Units.dp(72)
                        name: root.draft?.name ?? ""
                        source: root.card?.avatar ?? ""
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        UI.TypeText { Layout.fillWidth: true; text: root.draft?.id ? root.draft.name : "New character"; typescale: Typography.headline.small; color: Colors.onSurface; elide: Text.ElideRight }
                        UI.TypeText {
                            Layout.fillWidth: true
                            text: root.draft?.id ? root.draft.id.replace(/^\/home\/[^/]+/, "~") : "Saved to " + (Assistant.characterFolders[0] || "").replace(/^\/home\/[^/]+/, "~")
                            typescale: Typography.body.small
                            color: Colors.onSurfaceVariant
                            elide: Text.ElideMiddle
                        }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Spacing.space100
                    UI.Button {
                        objectName: "assistantChatWithCharacter"
                        visible: !!root.draft?.id
                        symbol: "chat"
                        text: "Chat with " + (root.draft?.name ?? "")
                        onClicked: root.chatRequested(root.draft.id)
                    }
                    UI.Button {
                        visible: !!root.draft?.id
                        variant: "tonal"
                        symbol: root.draft?.id === Assistant.defaultCharacter ? "star" : "star_outline"
                        text: root.draft?.id === Assistant.defaultCharacter ? "Default for new chats" : "Use for new chats"
                        onClicked: Assistant.defaultCharacter = root.draft.id === Assistant.defaultCharacter ? "" : root.draft.id
                    }
                }
                Repeater {
                    model: root.fields
                    delegate: AssistantTextArea {
                        id: fieldEditor
                        required property var modelData
                        Layout.fillWidth: true
                        label: modelData.label
                        supportingText: modelData.hint ?? ""
                        minimumHeight: Units.dp(modelData.lines > 1 ? 24 * modelData.lines : 48)
                        text: root.draft ? (root.draft[modelData.key] ?? "") : ""
                        onTextChanged: if (root.draft && root.draft[modelData.key] !== text) root.draft[modelData.key] = text
                    }
                }
                RowLayout {
                    spacing: Spacing.space200
                    UI.Button {
                        objectName: "assistantSaveCharacter"
                        symbol: "save"
                        text: root.draft?.id ? "Save card" : "Create card"
                        enabled: (root.draft?.name ?? "").trim().length > 0
                        onClicked: root.save()
                    }
                    UI.TypeText { text: root.status; typescale: Typography.body.medium; color: Colors.onSurfaceVariant }
                }
                Item { Layout.preferredHeight: Units.dp(24) }
            }
        }
    }
    UI.TypeText {
        visible: root.draft === null
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: Units.dp(150)
        text: "Pick a character to edit, or make a new one."
        typescale: Typography.body.large
        color: Colors.onSurfaceVariant
    }
}
