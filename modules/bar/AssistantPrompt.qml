import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist

// The assistant's prompt bar: a neutral pill whose edge lights up as you
// type (the assistant is listening) and carries the work while it answers.
// Enter sends; Shift+Enter starts a new line. While a reply is coming the
// button stops it. The leading buttons attach a screenshot of the screen
// behind (the panel asks for it) or the image you copied last; attachments
// show as thumbnails above the text until sent.
Assist.AssistSurface {
    id: root
    property alias text: input.text
    readonly property bool busy: Assistant.busy
    // Image files to send with the next message.
    property var attachments: []
    // The newest image in the clipboard history, or "".
    readonly property string copiedImage: {
        let newest = null;
        for (const entry of ClipboardHistory.entries)
            if (entry.kind === "image" && entry.path && (!newest || (entry.time ?? 0) > (newest.time ?? 0))) newest = entry;
        return newest ? newest.path : "";
    }
    function attach(path) { if (path && !attachments.includes(path)) attachments = attachments.concat([path]); }
    signal submitted(string text, var images)
    signal screenshotRequested()
    signal stopRequested()
    signal dismissRequested()

    function focusInput() { input.forceActiveFocus(); }
    function submit() {
        if (busy) { stopRequested(); return; }
        const value = input.text.trim();
        if (!value.length && !attachments.length) return;
        submitted(value, attachments);
        input.clear();
        attachments = [];
    }

    radius: Units.md.sys.shape.corner.extraLarge
    color: Colors.surfaceContainerHigh
    padding: Units.dp(8)
    assistState: busy ? Assistant.state : input.activeFocus && input.text.length ? "listening" : "idle"

    UI.Reveal {
        Layout.fillWidth: true
        Layout.leftMargin: Units.dp(8)
        Layout.topMargin: shown ? Units.dp(8) : 0
        Layout.preferredHeight: shown ? Units.dp(64) : 0
        Behavior on Layout.preferredHeight {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        }
        shown: root.attachments.length > 0
        Row {
            spacing: Spacing.space100
            Repeater {
                model: root.attachments
                delegate: AssistantImage {
                    required property string modelData
                    objectName: "assistantAttachment"
                    path: modelData
                    removable: true
                    onRemoveRequested: root.attachments = root.attachments.filter(path => path !== modelData)
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Spacing.space50
        UI.IconButton {
            objectName: "assistantScreenshot"
            Layout.alignment: Qt.AlignBottom
            size: 1
            variant: "standard"
            symbol: "screenshot_monitor"
            enabled: !root.busy
            accessibleName: "Attach a screenshot"
            onClicked: root.screenshotRequested()
        }
        UI.IconButton {
            objectName: "assistantCopiedImage"
            Layout.alignment: Qt.AlignBottom
            size: 1
            variant: "standard"
            symbol: "image"
            enabled: !root.busy && root.copiedImage.length > 0 && !root.attachments.includes(root.copiedImage)
            accessibleName: "Attach the image you copied last"
            onClicked: root.attach(root.copiedImage)
        }
        Controls.TextArea {
            id: input
            objectName: "assistantInput"
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumHeight: Units.dp(160)
            leftPadding: Units.dp(4)
            rightPadding: 0
            topPadding: Units.dp(10)
            bottomPadding: Units.dp(10)
            placeholderText: "Ask anything"
            wrapMode: TextEdit.Wrap
            color: Colors.onSurface
            placeholderTextColor: Colors.onSurfaceVariant
            font: Typography.body.large.font
            selectionColor: Colors.primary
            selectedTextColor: Colors.onPrimary
            background: null
            Accessible.name: "Ask the assistant"
            Keys.onPressed: event => {
                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                    root.submit();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    root.dismissRequested();
                    event.accepted = true;
                }
            }
        }
        UI.IconButton {
            objectName: "assistantSend"
            Layout.alignment: Qt.AlignBottom
            size: 1
            variant: root.busy || input.text.trim().length || root.attachments.length ? "filled" : "standard"
            symbol: root.busy ? "stop" : "arrow_upward"
            enabled: root.busy || input.text.trim().length > 0 || root.attachments.length > 0
            accessibleName: root.busy ? "Stop the reply" : "Send"
            onClicked: root.submit()
        }
    }
}
