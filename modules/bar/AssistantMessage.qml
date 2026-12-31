import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist

// One turn in the assistant panel. What you wrote sits in a bubble at the
// end side; the assistant's reply is plain text on the surface, led by the
// assist mark, so the content leads. Until its first words arrive the reply
// shows word placeholders. A reply that saved something to memory says so
// underneath; the newest carries the attribution, copy and try again.
Item {
    id: root
    property string role: "user"
    property string content: ""
    // Newline-separated image files sent with your turn.
    property string images: ""
    readonly property var imagePaths: images.length ? images.split("\n") : []
    property string turnState: "done"
    // What the reply saved to or removed from memory, one per line.
    property string notes: ""
    // Who replied: a character's name, or empty for the plain assistant.
    property string speaker: ""
    signal regenerateRequested()
    // The newest reply carries the attribution and a copy button.
    property bool last: false
    readonly property bool assistant: role === "assistant"
    readonly property bool waiting: assistant && turnState === "thinking" && !content.length
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)

    implicitHeight: assistant ? reply.implicitHeight : yours.implicitHeight

    // Your turn: any images, then the bubble, at the end side.
    Column {
        id: yours
        visible: !root.assistant
        width: parent.width
        spacing: Spacing.space100
        Row {
            x: yours.width - width
            visible: root.imagePaths.length > 0
            spacing: Spacing.space100
            Repeater {
                model: root.imagePaths
                delegate: AssistantImage {
                    required property string modelData
                    path: modelData
                    size: Units.dp(96)
                }
            }
        }
        Rectangle {
            id: bubble
            visible: root.content.length > 0
            x: yours.width - width
            width: Math.min(root.width * 0.8, userText.implicitWidth + Units.dp(32))
            height: userText.implicitHeight + Units.dp(20)
            radius: Units.md.sys.shape.corner.large
            color: Colors.surfaceContainerHighest
            UI.TypeText {
                id: userText
                x: Units.dp(16)
                y: Units.dp(10)
                width: Math.min(implicitWidth, root.width * 0.8 - Units.dp(32))
                text: root.content
                typescale: Typography.body.large
                color: Colors.onSurface
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
        }
    }

    // The assistant's turn.
    ColumnLayout {
        id: reply
        visible: root.assistant
        width: parent.width
        spacing: Spacing.space100
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space150
            Assist.AssistMark {
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: Units.dp(2)
                size: Units.dp(20)
                assistState: root.turnState
            }
            Item {
                Layout.fillWidth: true
                implicitHeight: (speakerLabel.visible ? speakerLabel.height + Units.dp(2) : 0) + (root.waiting ? placeholder.implicitHeight : replyText.implicitHeight)
                Behavior on implicitHeight {
                    enabled: !Motion.reducedMotion
                    NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
                }
                Assist.AssistPlaceholder {
                    id: placeholder
                    y: speakerLabel.visible ? speakerLabel.height + Units.dp(2) : 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    lines: 2
                    shown: root.waiting
                    assistState: root.turnState
                }
                UI.TypeText {
                    id: speakerLabel
                    visible: root.speaker.length > 0
                    text: root.speaker
                    typescale: Typography.label.large
                    color: Colors.onSurfaceVariant
                }
                UI.Reveal {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: speakerLabel.visible ? speakerLabel.height + Units.dp(2) : 0
                    implicitHeight: replyText.implicitHeight
                    hiddenScale: 1
                    shown: !root.waiting
                    UI.TypeText {
                        id: replyText
                        objectName: "assistantReplyText"
                        width: parent.width
                        text: root.content
                        typescale: Typography.body.large
                        color: root.turnState === "error" ? Colors.error : Colors.onSurface
                        wrapMode: Text.Wrap
                        textFormat: root.turnState === "error" ? Text.PlainText : Text.MarkdownText
                        onLinkActivated: link => Qt.openUrlExternally(link)
                    }
                }
            }
        }
        // What this reply saved to memory.
        Repeater {
            model: root.assistant && root.notes.length ? root.notes.split("\n") : []
            delegate: RowLayout {
                id: note
                required property string modelData
                Layout.fillWidth: true
                Layout.leftMargin: Units.dp(20) + Spacing.space150
                spacing: Spacing.space75
                UI.MaterialIcon {
                    icon: note.modelData.startsWith("Forgot") ? "bookmark_remove" : "bookmark_added"
                    iconSize: Units.dp(16)
                    color: AssistStyle.body
                }
                UI.TypeText {
                    objectName: "assistantMemoryNote"
                    Layout.fillWidth: true
                    text: note.modelData
                    typescale: Typography.body.small
                    color: Colors.onSurfaceVariant
                    wrapMode: Text.Wrap
                }
            }
        }
        UI.Reveal {
            Layout.fillWidth: true
            Layout.leftMargin: Units.dp(20) + Spacing.space150
            implicitHeight: footer.implicitHeight
            shown: root.last && root.turnState === "done"
            RowLayout {
                id: footer
                width: parent.width
                spacing: Spacing.space50
                Assist.AssistAttribution {
                    Layout.fillWidth: true
                    assistState: "done"
                    // Muse's replies carry its name; the rest came from the local model.
                    source: Assistant.museName.length && root.speaker === Assistant.museName ? Assistant.museName + " through Muse"
                        : AssistService.localModelName.length ? AssistService.localModelName : "a local model"
                }
                UI.IconButton {
                    size: 0
                    variant: "standard"
                    symbol: "content_copy"
                    accessibleName: "Copy reply"
                    onClicked: Quickshell.clipboardText = root.content
                }
                UI.IconButton {
                    objectName: "assistantRegenerate"
                    size: 0
                    variant: "standard"
                    symbol: "refresh"
                    accessibleName: "Try again"
                    onClicked: root.regenerateRequested()
                }
            }
        }
    }
}
