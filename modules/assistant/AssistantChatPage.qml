import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "../.."
import "../bar" as Bar
import "../../components" as UI
import "../../components/assist" as Assist

// The open chat in the Assistant app: who you're talking to, the
// conversation and the prompt bar. Shares the chat with the Mod+A panel.
Item {
    id: root
    signal screenshotRequested()
    signal sidebarToggled()
    property bool sidebarOpen: true
    readonly property alias prompt: prompt
    readonly property var whoNames: ["Assistant"].concat(Assistant.characters.map(card => card.name))

    function scrollToEnd() { conversation.positionViewAtEnd(); }

    RowLayout {
        id: header
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: Units.dp(8); rightMargin: Units.dp(16); topMargin: Units.dp(8) }
        spacing: Spacing.space100
        UI.IconButton {
            size: 1
            variant: "standard"
            symbol: root.sidebarOpen ? "left_panel_close" : "left_panel_open"
            accessibleName: root.sidebarOpen ? "Hide chats" : "Show chats"
            onClicked: root.sidebarToggled()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            UI.TypeText {
                Layout.fillWidth: true
                text: Assistant.current ? Assistant.chatTitle(Assistant.current) : "New chat"
                typescale: Typography.title.large
                color: Colors.onSurface
                elide: Text.ElideRight
            }
            UI.TypeText {
                Layout.fillWidth: true
                text: Assistant.sourceLine
                typescale: Typography.body.small
                color: Assistant.museOffline ? Colors.error : Colors.onSurfaceVariant
                elide: Text.ElideRight
            }
        }
        UI.IconButton {
            objectName: "assistantAppCall"
            visible: Assistant.usesMuse
            size: 1
            variant: "tonal"
            symbol: "call"
            enabled: Assistant.museConnected && !MuseCall.active
            accessibleName: "Call " + Assistant.speakerName
            onClicked: MuseCall.start(false)
        }
        UI.IconButton {
            objectName: "assistantAppCallVideo"
            visible: Assistant.usesMuse && MuseAvatar.videoCalls
            size: 1
            variant: "tonal"
            symbol: "videocam"
            enabled: Assistant.museConnected && !MuseCall.active
            accessibleName: "Video call " + Assistant.speakerName
            onClicked: MuseCall.start(true)
        }
        UI.TypeText { text: "Talking to"; typescale: Typography.label.large; color: Colors.onSurfaceVariant }
        // With Muse answering, it's your Muse you talk to; characters are for
        // the local model.
        RowLayout {
            visible: Assistant.usesMuse
            Layout.preferredWidth: Units.dp(220)
            spacing: Spacing.space100
            Assist.AssistMark { visible: !face.visible; size: Units.dp(18); assistState: Assistant.museConnected ? "idle" : "error" }
            Bar.MuseFace { id: face; visible: MuseAvatar.face.length > 0; Layout.preferredWidth: Units.dp(28); Layout.preferredHeight: Units.dp(28); shape: "circle" }
            UI.TypeText { objectName: "assistantMuseName"; Layout.fillWidth: true; text: Assistant.speakerName; typescale: Typography.title.small; color: Colors.onSurface; elide: Text.ElideRight }
        }
        UI.ComboBox {
            objectName: "assistantWho"
            visible: !Assistant.usesMuse
            Layout.preferredWidth: Units.dp(220)
            model: root.whoNames
            currentIndex: Assistant.character ? 1 + Assistant.characters.findIndex(card => card.id === Assistant.character.id) : 0
            Accessible.name: "Who you're talking to"
            onActivated: index => Assistant.setCharacter(index === 0 ? "" : Assistant.characters[index - 1].id)
        }
    }

    // Nothing said yet: the orb and a few ways to start.
    UI.Reveal {
        anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: promptArea.top }
        shown: Assistant.turns.count === 0
        ColumnLayout {
            anchors.centerIn: parent
            spacing: Spacing.space200
            Assist.AssistOrb {
                Layout.alignment: Qt.AlignHCenter
                size: Units.dp(88)
                assistState: prompt.assistState === "listening" ? "listening" : "idle"
            }
            UI.TypeText {
                Layout.alignment: Qt.AlignHCenter
                text: Assistant.usesMuse ? "Ask " + Assistant.speakerName : Assistant.character ? "Say hello to " + Assistant.character.name : "How can I help?"
                typescale: Typography.headline.small
                color: Colors.onSurface
            }
            Flow {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Units.dp(520)
                visible: !Assistant.character || Assistant.usesMuse
                spacing: Spacing.space100
                Repeater {
                    model: ["Summarise my notifications", "Help me reply to my latest message", "What do you remember about me?"]
                    delegate: Assist.AssistChip {
                        required property string modelData
                        text: modelData
                        assistState: "idle"
                        onClicked: { Assistant.send(modelData); root.scrollToEnd(); }
                    }
                }
            }
        }
    }

    ListView {
        id: conversation
        objectName: "assistantAppConversation"
        anchors { top: header.bottom; topMargin: Units.dp(12); bottom: promptArea.top; bottomMargin: Units.dp(12); horizontalCenter: parent.horizontalCenter }
        width: Math.min(parent.width - Units.dp(48), Units.dp(760))
        clip: true
        spacing: Units.dp(20)
        model: Assistant.turns
        boundsBehavior: Flickable.StopAtBounds
        onContentHeightChanged: if (atYEnd || Assistant.busy) positionViewAtEnd()
        onCountChanged: positionViewAtEnd()
        delegate: Bar.AssistantMessage {
            // Passed through `model`: required properties named after the
            // roles would shadow the message's own role and content.
            required property var model
            required property int index
            width: ListView.view.width
            role: model.role
            content: model.content
            images: model.images ?? ""
            notes: model.notes ?? ""
            speaker: Assistant.speakerOf(model)
            turnState: model.phase
            last: index === Assistant.turns.count - 1
            onRegenerateRequested: Assistant.regenerate()
        }
        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.fallback("default", "effects", Motion.scheme).curve }
        }
    }
    UI.ScrollBar {
        anchors { top: conversation.top; bottom: conversation.bottom; right: parent.right; rightMargin: Units.dp(4) }
        flickable: conversation
        visibility: "interact"
        style: "standard"
    }

    Item {
        id: promptArea
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: prompt.height + Units.dp(32)
        Bar.AssistantPrompt {
            id: prompt
            anchors.horizontalCenter: parent.horizontalCenter
            y: Units.dp(8)
            width: Math.min(parent.width - Units.dp(32), Units.dp(792))
            onSubmitted: (text, images) => { Assistant.send(text, images); root.scrollToEnd(); }
            onStopRequested: Assistant.stop()
            onScreenshotRequested: root.screenshotRequested()
        }
    }

}
