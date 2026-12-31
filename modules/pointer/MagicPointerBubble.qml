pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist
import "../bar" as Bar

// The magic pointer's bubble: frosted glass over the screen behind it, lit at
// the edge with assist energy and a haze of dots rising from its foot. It
// holds what you picked, then you type straight into it; the answer appears
// in place, with follow-ups, copy and Continue in chat.
UI.Reveal {
    id: root
    required property var pointer
    // The frozen screen, blurred behind the glass.
    property Item backdrop: null
    width: Units.dp(400)
    height: column.implicitHeight + padding * 2
    transformOrigin: Item.TopLeft
    readonly property real padding: Units.dp(20)
    readonly property real radius: Units.dp(32)
    readonly property bool answering: pointer.replyState !== "idle"
    readonly property string assistState: answering ? pointer.replyState : "listening"
    readonly property var suggestions: ["Explain this", "Summarise this", "Help me reply to this", "Pull out the text"]
    readonly property var effects: Motion.fallback("default", "effects", Motion.scheme)
    onShownChanged: if (shown) { input.text = ""; Qt.callLater(() => input.forceActiveFocus()); }

    function submit() {
        const text = input.text.trim();
        if (!text.length) return;
        pointer.ask(text);
        input.text = "";
    }

    // A soft blue glow around the glass.
    Rectangle {
        id: glowShape
        anchors.fill: parent
        radius: root.radius
        color: AssistStyle.tailFor(root.assistState)
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: glowShape
        blurEnabled: true
        blurMax: Units.dp(40)
        blur: 1
        autoPaddingEnabled: true
        opacity: AssistStyle.busy(root.assistState) ? 0.55 : 0.32
        Behavior on opacity { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
    }

    // The glass: the screen behind, blurred, under a thin tint.
    Item {
        id: glass
        anchors.fill: parent
        visible: false
        layer.enabled: true
        ShaderEffectSource {
            id: behind
            anchors.fill: parent
            sourceItem: root.backdrop
            sourceRect: root.backdrop ? Qt.rect(root.x - root.backdrop.x, root.y - root.backdrop.y, root.width, root.height) : Qt.rect(0, 0, 0, 0)
            live: false
            visible: false
            // Refresh when the bubble lands somewhere new.
            Connections {
                target: root
                function onXChanged() { behind.scheduleUpdate(); }
                function onYChanged() { behind.scheduleUpdate(); }
                function onHeightChanged() { behind.scheduleUpdate(); }
                function onShownChanged() { behind.scheduleUpdate(); }
            }
        }
        MultiEffect {
            anchors.fill: parent
            source: behind
            blurEnabled: true
            blurMax: Units.dp(64)
            blur: 1
            saturation: 0.15
        }
        Rectangle {
            anchors.fill: parent
            color: Colors.surfaceContainer
            opacity: 0.28
        }
        // Energy rising from the foot.
        Rectangle {
            anchors.fill: parent
            opacity: AssistStyle.busy(root.assistState) ? 0.5 : 0.32
            Behavior on opacity { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
            gradient: Gradient {
                GradientStop { position: 0.35; color: "transparent" }
                GradientStop { position: 1; color: AssistStyle.tailFor("idle") }
            }
        }
        // Dots rising from the foot, fading as they climb.
        Canvas {
            id: haze
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.min(parent.height * 0.6, Units.dp(96))
            opacity: 0.55
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const context = getContext("2d");
                context.reset();
                const step = Units.dp(5);
                context.fillStyle = AssistStyle.tailFor("idle");
                for (let y = height - step / 2; y > 0; y -= step) {
                    const rise = 1 - y / height;
                    const dot = step * 0.36 * (1 - rise) ;
                    if (dot < 0.3) continue;
                    const row = Math.round(y / step);
                    for (let x = (row % 2 ? step / 2 : 0); x < width; x += step) {
                        context.globalAlpha = 0.9 * (1 - rise);
                        context.beginPath();
                        context.arc(x, y, dot, 0, Math.PI * 2);
                        context.fill();
                    }
                }
            }
        }
    }
    Rectangle { id: glassMask; anchors.fill: parent; radius: root.radius; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        source: glass
        maskEnabled: true
        maskSource: glassMask
    }
    // The lit edge.
    Assist.AssistGradient {
        anchors.fill: parent
        radius: root.radius
        outline: true
        outlineWidth: Units.dp(1.5)
        solid: true
        assistState: root.assistState
        angle: 90
        position: 1
        tailLength: 1.6
        opacity: 0.9
    }

    ColumnLayout {
        id: column
        x: root.padding
        y: root.padding
        width: root.width - root.padding * 2
        spacing: Spacing.space150

        // What you picked.
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.space150
            Bar.AssistantImage {
                Layout.alignment: Qt.AlignTop
                size: Units.dp(96)
                path: root.pointer.cropReady ? root.pointer.crop : ""
                opacity: root.pointer.cropReady ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.effects.curve } }
            }
            Item { Layout.fillWidth: true }
            UI.IconButton {
                Layout.alignment: Qt.AlignTop
                objectName: "pointerClose"
                size: 0
                variant: "standard"
                symbol: "close"
                accessibleName: "Close"
                onClicked: root.pointer.cancel()
            }
        }

        // The question you asked, then the answer.
        UI.TypeText {
            visible: root.answering
            Layout.fillWidth: true
            text: root.pointer.exchange.filter(turn => turn.role === "user").slice(-1)[0]?.content ?? ""
            typescale: Typography.label.large
            color: Colors.onSurfaceVariant
            elide: Text.ElideRight
        }
        // With Muse answering, who it is.
        UI.TypeText {
            objectName: "pointerSpeaker"
            visible: root.answering && Assistant.usesMuse
            Layout.fillWidth: true
            text: Assistant.speakerName + (Assistant.museConnected ? " · through Muse" : " · Muse isn't connected")
            typescale: Typography.label.medium
            color: Assistant.museConnected ? AssistStyle.tailFor("idle") : Colors.error
            elide: Text.ElideRight
        }
        Assist.AssistPlaceholder {
            Layout.fillWidth: true
            visible: root.pointer.replyState === "thinking"
            assistState: "generating"
            lines: 3
        }
        UI.TypeText {
            objectName: "pointerReply"
            Layout.fillWidth: true
            visible: root.pointer.reply.length > 0
            text: root.pointer.reply
            textFormat: root.pointer.replyState === "error" ? Text.PlainText : Text.MarkdownText
            typescale: Typography.body.large
            color: root.pointer.replyState === "error" ? Colors.error : Colors.onSurface
            wrapMode: Text.Wrap
            onLinkActivated: link => Qt.openUrlExternally(link)
        }
        Repeater {
            model: root.pointer.notes.length ? root.pointer.notes.split("\n") : []
            delegate: RowLayout {
                id: note
                required property string modelData
                Layout.fillWidth: true
                spacing: Spacing.space100
                UI.MaterialIcon { icon: "bookmark"; iconSize: Units.dp(16); color: Colors.onSurfaceVariant }
                UI.TypeText { Layout.fillWidth: true; text: note.modelData; typescale: Typography.body.small; color: Colors.onSurfaceVariant; wrapMode: Text.Wrap }
            }
        }

        // Before asking: a few ideas.
        Flow {
            visible: !root.answering
            Layout.fillWidth: true
            spacing: Spacing.space100
            Repeater {
                model: root.suggestions
                delegate: Assist.AssistChip {
                    required property string modelData
                    text: modelData
                    onClicked: root.pointer.ask(modelData)
                }
            }
        }

        // You type straight into the glass.
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Units.dp(4)
            spacing: Spacing.space100
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(Units.dp(32), input.implicitHeight)
                TextEdit {
                    id: input
                    objectName: "pointerQuestion"
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    font: Typography.title.medium.font
                    color: Colors.onSurface
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.onPrimary
                    wrapMode: TextEdit.Wrap
                    readOnly: AssistService.busy && AssistService.requester === "pointer"
                    cursorDelegate: Rectangle {
                        width: Units.dp(2)
                        color: AssistStyle.tailFor("idle")
                        visible: input.activeFocus && !input.readOnly
                        SequentialAnimation on opacity {
                            running: input.activeFocus && !Motion.reducedMotion
                            loops: Animation.Infinite
                            NumberAnimation { to: 0; duration: 500; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine }
                        }
                    }
                    Keys.onReturnPressed: event => { if (event.modifiers & Qt.ShiftModifier) event.accepted = false; else root.submit(); }
                    Keys.onEnterPressed: root.submit()
                    Keys.onEscapePressed: root.pointer.cancel()
                    Accessible.role: Accessible.EditableText
                    Accessible.name: root.answering ? "Ask a follow-up" : "Ask about this"
                }
                UI.TypeText {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !input.text.length
                    text: root.answering ? "Ask a follow-up" : "Ask about this"
                    typescale: Typography.title.medium
                    color: Colors.onSurfaceVariant
                    opacity: 0.8
                }
            }
            // Copy and Continue in chat, once there's an answer.
            UI.IconButton {
                visible: root.pointer.replyState === "done"
                size: 0
                variant: "standard"
                symbol: "content_copy"
                accessibleName: "Copy the answer"
                onClicked: { copier.text = root.pointer.reply; copier.selectAll(); copier.copy(); }
            }
            UI.IconButton {
                objectName: "pointerContinue"
                visible: root.pointer.replyState === "done"
                size: 0
                variant: "standard"
                symbol: "open_in_new"
                accessibleName: "Continue in chat"
                onClicked: root.pointer.continueInChat()
            }
            // The mark, which sends once there's something to send.
            Controls.AbstractButton {
                id: send
                implicitWidth: Units.dp(36)
                implicitHeight: Units.dp(36)
                enabled: input.text.trim().length > 0 && !input.readOnly
                onClicked: root.submit()
                Accessible.name: "Ask"
                contentItem: Item {
                    Assist.AssistMark {
                        anchors.centerIn: parent
                        size: Units.dp(24)
                        assistState: root.assistState
                        opacity: send.enabled ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: root.effects.duration } }
                    }
                    UI.MaterialIcon {
                        anchors.centerIn: parent
                        icon: "arrow_upward"
                        iconSize: Units.dp(24)
                        color: AssistStyle.tailFor("idle")
                        opacity: send.enabled ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: root.effects.duration } }
                    }
                }
                background: Rectangle {
                    radius: width / 2
                    color: Colors.onSurface
                    opacity: send.enabled ? StateLayer.opacityFor(true, send.down, send.visualFocus, send.hovered) : 0
                }
            }
        }
        TextEdit { id: copier; visible: false }
    }
}
