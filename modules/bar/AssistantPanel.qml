pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist

// The assistant, opened with Mod+A (scripts/assistant): a sheet over the
// shelf for talking to the local model, in the open chat of the Assistant
// app (Assistant singleton), so it is still there when the panel opens
// again. New chat starts another; the app has the rest.
PanelWindow {
    id: root
    readonly property var nativeWindow: root.contentItem.Window.window
    property bool focusArmed: false
    visible: false
    color: "transparent"
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-assistant"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !sheetMotion.closing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var suggestions: [
        "Summarise my notifications",
        "Help me reply to my latest message",
        "What can you help me with?"
    ]

    function open() {
        if (root.visible && sheetMotion.targetOpen) return;
        focusArmed = false;
        visible = true;
        sheetMotion.open();
        conversation.positionViewAtEnd();
        armGrab.restart();
    }
    function close() {
        if (!visible || sheetMotion.closing) return;
        armGrab.stop();
        focusArmed = false;
        sheetMotion.close();
    }
    function toggle() { if (visible && !sheetMotion.closing) close(); else open(); }
    function ask(text, images) {
        Assistant.send(text, images);
        conversation.positionViewAtEnd();
    }
    // Screenshots of what's behind the panel: it steps aside while grim
    // captures this monitor, then comes back with the image attached. They
    // go in the runtime folder, which empties when you log out.
    property bool capturing: false
    readonly property string shotFolder: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/alvarium-assistant"
    function screenshot() {
        if (capturing || !screen) return;
        capturing = true;
        armGrab.stop();
        focusArmed = false;
        visible = false;
        shotDelay.restart();
    }
    Timer {
        id: shotDelay
        // Long enough for the compositor to drop the panel from the frame.
        interval: 180
        onTriggered: {
            const file = root.shotFolder + "/shot-" + Date.now() + ".png";
            shooter.file = file;
            shooter.command = ["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1" && grim -o "$2" "$3"', "sh", root.shotFolder, root.screen.name, file];
            shooter.running = true;
        }
    }
    Process {
        id: shooter
        property string file: ""
        onExited: exitCode => {
            root.capturing = false;
            root.open();
            if (exitCode === 0) prompt.attach(file);
        }
    }
    onVisibleChanged: if (!visible) { armGrab.stop(); focusArmed = false; sheetMotion.reset(); }

    IpcHandler {
        target: "assistant-" + (root.screen?.name ?? "default")
        function open(): void { root.open(); }
        function close(): void { root.close(); }
        function toggle(): void { root.toggle(); }
        // Sends text with anything already attached, as if typed.
        function ask(text: string): void { root.open(); prompt.text = text; prompt.submit(); }
        function screenshot(): void { root.screenshot(); }
    }
    UI.SheetMotion {
        id: sheetMotion
        travel: surface.height + Units.shelfHeight + Units.dp(8)
        sheetHeight: surface.height
        onDismissed: root.visible = false
    }
    Rectangle {
        anchors.fill: parent
        color: Colors.scrim
        opacity: 0.32 * sheetMotion.exposure
    }
    PanelDismissArea {
        anchors.fill: parent
        panel: surface
        active: root.visible && !sheetMotion.closing
        onDismissRequested: root.close()
    }
    Connections {
        target: root.nativeWindow
        function onActiveChanged() {
            if (root.focusArmed && root.visible && !root.nativeWindow.active) root.close();
        }
    }
    Timer {
        id: armGrab
        interval: Motion.durationShort3
        onTriggered: if (root.visible && !sheetMotion.closing) {
            prompt.focusInput();
            root.focusArmed = true;
        }
    }

    Rectangle {
        id: surface
        objectName: "assistantSurface"
        x: (root.width - width) / 2
        y: root.height - Units.shelfHeight - Units.dp(8) - height + sheetMotion.offset
        width: Math.min(Units.dp(640), root.width - Units.dp(32))
        height: Math.min(Units.dp(680), root.height - Units.shelfHeight - Units.dp(24))
        radius: Units.md.sys.shape.corner.extraLarge
        color: Colors.surface
        enabled: !sheetMotion.closing
        Keys.onEscapePressed: root.close()
        SurfaceElevation {
            anchors.fill: parent
            z: -1
            radius: surface.radius
            level: ElevationStyle.quickSettingsLevel
        }

        RowLayout {
            id: header
            x: Units.dp(24)
            y: Units.dp(16)
            width: parent.width - Units.dp(24) - Units.dp(12)
            spacing: Spacing.space100
            // Your Muse's face, when it's the one answering.
            MuseFace {
                objectName: "assistantMuseFace"
                visible: Assistant.usesMuse && MuseAvatar.face.length > 0
                Layout.preferredWidth: Units.dp(40)
                Layout.preferredHeight: Units.dp(40)
                Layout.rightMargin: Spacing.space100
                shape: "circle"
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                UI.TypeText { text: Assistant.assistantName; typescale: Typography.title.large; color: Colors.onSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: Assistant.sourceLine
                    typescale: Typography.body.small
                    color: Assistant.museOffline ? Colors.error : Colors.onSurfaceVariant
                    elide: Text.ElideRight
                }
            }
            UI.IconButton {
                objectName: "assistantCall"
                visible: Assistant.usesMuse
                size: 1
                variant: "standard"
                symbol: "call"
                enabled: Assistant.museConnected && !MuseCall.active
                accessibleName: "Call " + Assistant.speakerName
                onClicked: MuseCall.start(false)
            }
            UI.IconButton {
                objectName: "assistantCallVideo"
                visible: Assistant.usesMuse && MuseAvatar.videoCalls
                size: 1
                variant: "standard"
                symbol: "videocam"
                enabled: Assistant.museConnected && !MuseCall.active
                accessibleName: "Video call " + Assistant.speakerName
                onClicked: MuseCall.start(true)
            }
            UI.IconButton {
                objectName: "assistantNewChat"
                size: 1
                variant: "standard"
                symbol: "edit_square"
                enabled: Assistant.turns.count > 0
                accessibleName: "New chat"
                onClicked: { Assistant.newChat(); prompt.focusInput(); }
            }
            UI.IconButton {
                objectName: "assistantOpenApp"
                size: 1
                variant: "standard"
                symbol: "open_in_new"
                accessibleName: "Open in the Assistant app"
                onClicked: { root.close(); Quickshell.execDetached([decodeURIComponent(Qt.resolvedUrl("../../scripts/launch-alvarium-app").toString().replace(/^file:\/\//, "")), "assistant"]); }
            }
            UI.IconButton {
                size: 1
                variant: "standard"
                symbol: "close"
                accessibleName: "Close the assistant"
                onClicked: root.close()
            }
        }

        // No conversation yet: the orb at rest and a few ways to start.
        UI.Reveal {
            id: welcome
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.bottom: prompt.top
            shown: Assistant.turns.count === 0 && (!Assistant.character || Assistant.usesMuse)
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - Units.dp(48)
                spacing: Spacing.space200
                Assist.AssistOrb {
                    Layout.alignment: Qt.AlignHCenter
                    size: Units.dp(72)
                    assistState: prompt.assistState === "listening" ? "listening" : "idle"
                }
                UI.TypeText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Assistant.usesMuse ? "Ask " + Assistant.speakerName : "How can I help?"
                    typescale: Typography.headline.small
                    color: Colors.onSurface
                }
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 0
                    Repeater {
                        model: root.suggestions
                        delegate: Assist.AssistChip {
                            required property string modelData
                            Layout.alignment: Qt.AlignHCenter
                            objectName: "assistantSuggestion"
                            text: modelData
                            assistState: "idle"
                            onClicked: root.ask(modelData)
                        }
                    }
                }
            }
        }

        ListView {
            id: conversation
            objectName: "assistantConversation"
            x: Units.dp(24)
            anchors.top: header.bottom
            anchors.topMargin: Units.dp(12)
            anchors.bottom: prompt.top
            anchors.bottomMargin: Units.dp(12)
            width: parent.width - Units.dp(48)
            clip: true
            spacing: Units.dp(20)
            model: Assistant.turns
            boundsBehavior: Flickable.StopAtBounds
            // Keep the newest words in view while a reply streams in.
            onContentHeightChanged: if (atYEnd || Assistant.busy) positionViewAtEnd()
            delegate: AssistantMessage {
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
                onRegenerateRequested: Assistant.regenerate()
                last: index === Assistant.turns.count - 1
            }
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.fallback("default", "effects", Motion.scheme).duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.fallback("default", "effects", Motion.scheme).curve }
                    NumberAnimation { property: "y"; from: conversation.contentHeight; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
                }
            }
        }
        UI.ScrollBar {
            anchors { top: conversation.top; bottom: conversation.bottom; right: parent.right; rightMargin: Units.dp(4) }
            flickable: conversation
            visibility: "interact"
            style: "standard"
        }

        AssistantPrompt {
            id: prompt
            x: Units.dp(16)
            width: parent.width - Units.dp(32)
            y: parent.height - height - Units.dp(16)
            onSubmitted: (text, images) => root.ask(text, images)
            onScreenshotRequested: root.screenshot()
            onStopRequested: Assistant.stop()
            onDismissRequested: root.close()
        }

    }
}
