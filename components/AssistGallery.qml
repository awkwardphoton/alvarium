pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "." as UI
import "assist" as Assist

// The assist design set: how AI-assisted content looks and moves in Alvarium.
ColumnLayout {
    id: root
    property string assistState: AssistStyle.states[stateSelector.currentIndex] ?? "done"
    readonly property var stateLabels: ({idle: "Idle", listening: "Listening", thinking: "Thinking",
        generating: "Generating", done: "Done", error: "Error"})
    spacing: Spacing.space300

    // While live, the page follows a real request to AssistService.
    property bool live: false
    readonly property var sampleNotifications: [
        "Messages · Riley: are we still on for Saturday?",
        "Messages · Riley: I can bring the car if you want",
        "Amazon: Your package arrives tomorrow between 9 am and 1 pm",
        "Calendar: Design review moved from 2 pm to 3 pm"
    ]
    function select(state) { stateSelector.selectedIndices = [AssistStyle.states.indexOf(state)]; }
    function playDemo() { live = false; AssistService.cancel(); demo.restart(); }
    function askModel() {
        demo.stop();
        live = true;
        AssistService.ask("You summarise desktop notifications. Reply with one or two short, plain sentences covering what matters. No preamble, lists or emoji.",
            root.sampleNotifications.join("\n"));
    }
    Connections {
        target: AssistService
        function onStateChanged() { if (root.live) root.select(AssistService.state); }
    }

    // A scripted run through one request, from ready to finished.
    SequentialAnimation {
        id: demo
        ScriptAction { script: root.select("idle") }
        PauseAnimation { duration: 1500 }
        ScriptAction { script: root.select("listening") }
        PauseAnimation { duration: 3000 }
        ScriptAction { script: root.select("thinking") }
        PauseAnimation { duration: 3500 }
        ScriptAction { script: root.select("generating") }
        PauseAnimation { duration: 4000 }
        ScriptAction { script: root.select("done") }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText {
            Layout.fillWidth: true
            text: "Assist shows a model's work as energy: luminous colour, translucent layers and gradients that respond to what the assistant is doing. A core blue hue-shifts into a hand-picked, brighter periwinkle and meets it in the violet of the AI edit bubble. Containers stay neutral so content leads, and energy appears only while it helps."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Use it only on AI output, never as decoration, so it always means the same thing. Clear cues for listening, thinking and answering take the mystery out of when AI steps in."
            typescale: Typography.title.small
            color: UI.Theme.onSurface
            wrapMode: Text.WordWrap
        }
        UI.SegmentedButton {
            id: stateSelector
            objectName: "assistStateSelector"
            Layout.fillWidth: true
            selectedIndices: [AssistStyle.states.indexOf("thinking")]
            segments: AssistStyle.states.map(state => ({text: root.stateLabels[state]}))
            onActivated: { demo.stop(); if (root.live) { root.live = false; AssistService.cancel(); } }
        }
        UI.Button {
            objectName: "assistDemoButton"
            variant: "tonal"
            symbol: demo.running ? "stop" : "play_arrow"
            text: demo.running ? "Stop demo" : "Play demo"
            onClicked: demo.running ? demo.stop() : root.playDemo()
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Presence"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Like a conversation: the orb pulses gently at rest, gathers presence in ripples while listening, shifts into a morphing Material shape while thinking, and recedes the moment the answer is ready. The mark labels assisted content; its translucent layer circles the core while busy."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Spacing.space300
            Layout.bottomMargin: Spacing.space300
            spacing: Spacing.space600
            Assist.AssistOrb {
                objectName: "assistOrb"
                Layout.leftMargin: Spacing.space400
                assistState: root.assistState
            }
            Repeater {
                model: [40, 24, 16]
                delegate: Assist.AssistMark {
                    required property int modelData
                    size: Units.dp(modelData)
                    assistState: root.assistState
                    Layout.alignment: Qt.AlignVCenter
                }
            }
            Item { Layout.fillWidth: true }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Light density"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Each state carries as much light as its work is complex: dim at rest, brightest while thinking, receding as the answer arrives."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Spacing.space200
            spacing: Spacing.space200
            Repeater {
                model: AssistStyle.states.slice().sort((a, b) => AssistStyle.density(a) - AssistStyle.density(b))
                delegate: ColumnLayout {
                    id: level
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Spacing.space150
                    Assist.AssistOrb {
                        Layout.alignment: Qt.AlignHCenter
                        size: Units.dp(48)
                        assistState: level.modelData
                    }
                    UI.TypeText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.stateLabels[level.modelData]
                        typescale: Typography.label.medium
                        color: UI.Theme.onSurfaceVariant
                    }
                }
            }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Surface"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Energy rises from the lower edge while the assistant works. The edge circles while thinking, sweeps in the reading direction while generating and recedes once done. Until the first words arrive, neutral word pills light up with the gradient in reading order."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        Assist.AssistSurface {
            id: surface
            objectName: "assistSurface"
            Layout.fillWidth: true
            Layout.topMargin: Spacing.space200
            assistState: root.assistState
            // Live text streams in as it arrives, so pills only cover the wait.
            readonly property bool writing: root.assistState === "thinking" || (!root.live && root.assistState === "generating")
            RowLayout {
                spacing: Spacing.space150
                Assist.AssistMark { size: Units.dp(20); assistState: root.assistState }
                UI.TypeText { text: "Notification summary"; typescale: Typography.title.small; color: UI.Theme.onSurface }
            }
            Item {
                Layout.fillWidth: true
                implicitHeight: Math.max(placeholder.implicitHeight, summary.implicitHeight)
                Behavior on implicitHeight { NumberAnimation { duration: Motion.fallback("default", "effects", Motion.scheme).duration } }
                Assist.AssistPlaceholder {
                    id: placeholder
                    anchors.left: parent.left
                    anchors.right: parent.right
                    shown: surface.writing
                    assistState: root.assistState
                }
                UI.Reveal {
                    id: summary
                    anchors.left: parent.left
                    anchors.right: parent.right
                    implicitHeight: summaryText.implicitHeight
                    hiddenScale: 1
                    shown: !surface.writing
                    UI.TypeText {
                        id: summaryText
                        width: parent.width
                        text: root.live ? (root.assistState === "error" ? AssistService.errorMessage : AssistService.text)
                            : root.assistState === "error" ? "Couldn't summarise your notifications. Try again in a moment."
                            : root.assistState === "idle" || root.assistState === "listening" ? "Ask for a summary of what you missed."
                            : "Three messages from Riley about Saturday's plans, a package arriving tomorrow, and a calendar change: the 2 pm review moved to 3 pm."
                        typescale: Typography.body.medium
                        color: root.assistState === "error" ? UI.Theme.error : UI.Theme.onSurface
                        wrapMode: Text.WordWrap
                    }
                }
            }
            UI.Reveal {
                Layout.fillWidth: true
                implicitHeight: attribution.implicitHeight
                shown: root.assistState === "done"
                Assist.AssistAttribution { id: attribution; width: parent.width; source: root.live && AssistService.modelName.length ? AssistService.modelName : "a local model" }
            }
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Ask your model sends these sample notifications to " + AssistService.endpoint + ":\n" + root.sampleNotifications.join("\n")
            typescale: Typography.body.small
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        UI.Button {
            objectName: "assistAskButton"
            variant: "tonal"
            symbol: AssistService.busy ? "stop" : "send"
            text: AssistService.busy ? "Stop" : "Ask your model"
            onClicked: if (AssistService.busy) { root.live = false; AssistService.cancel(); } else root.askModel()
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Dot grid"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "The canvas the assistant draws on, behind moments that show the screen or a gesture. It fades toward the edges so what's drawn over it leads."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Units.dp(160)
            radius: Units.md.sys.shape.corner.large
            color: UI.Theme.surfaceContainer
            clip: true
            Assist.AssistDotGrid { objectName: "assistDotGrid"; anchors.fill: parent }
            Assist.AssistMark { anchors.centerIn: parent; size: Units.dp(40); assistState: root.assistState }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Suggestions"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        Flow {
            Layout.fillWidth: true
            spacing: Spacing.space100
            Repeater {
                model: ["Reply to Riley", "Add to calendar", "Track package"]
                delegate: Assist.AssistChip {
                    required property string modelData
                    text: modelData
                    assistState: root.assistState
                }
            }
            Assist.AssistChip { text: "Unavailable"; enabled: false }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Colour and layers"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Colours are hand-picked pairs, not formula steps: the core blue holds, then rotates into its brighter neighbour as it gains luminance. Where translucent layers cross they light a third hue (1 + 1 = 3), the sign that energy is active."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.topMargin: Spacing.space200
            spacing: Spacing.space400
            Rectangle {
                objectName: "assistEnergyPill"
                Layout.preferredWidth: Units.dp(56)
                Layout.preferredHeight: Units.dp(96)
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: AssistStyle.tail }
                    GradientStop { position: AssistStyle.bodyStop; color: AssistStyle.tail }
                    GradientStop { position: 0.75; color: AssistStyle.body }
                    GradientStop { position: 1; color: AssistStyle.edge }
                }
            }
            Assist.AssistMark { size: Units.dp(96); assistState: root.assistState }
            Assist.AssistMark { size: Units.dp(48); assistState: root.assistState }
            Assist.AssistMark { size: Units.dp(24); assistState: root.assistState }
        }
    }

    UI.SettingsSection {
        Layout.fillWidth: true
        UI.TypeText { text: "Directional gradient"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
        UI.TypeText {
            Layout.fillWidth: true
            text: "Blue tail, violet body and a thin periwinkle edge. The edge points the way energy moves: with the reading direction for output, from the user towards the assistant for input, and outward for listening."
            typescale: Typography.body.medium
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Spacing.space200
            rowSpacing: Spacing.space100
            Repeater {
                model: [{angle: 0, label: "Forward"}, {angle: 90, label: "Down"}, {angle: 180, label: "Back"}, {angle: -45, label: "Rising"}]
                delegate: ColumnLayout {
                    id: swatch
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Spacing.space100
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Units.dp(96)
                        radius: Units.md.sys.shape.corner.large
                        color: UI.Theme.surfaceContainerLowest
                        Assist.AssistGradient {
                            anchors.fill: parent
                            radius: parent.radius
                            angle: swatch.modelData.angle
                            // Stop short of the far side so the crisp edge shows.
                            position: 0.8
                            tailLength: 0.8
                            assistState: root.assistState
                        }
                    }
                    UI.TypeText { text: swatch.modelData.label; typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                }
            }
        }
    }
}
