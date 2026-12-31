import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

// Which model the assistant runs and how it answers. Models are the GGUF
// files in your models folder; choosing one restarts the server unit with it
// (scripts/assistant-server). A model with a matching vision projector can
// read images.
Controls.ScrollView {
    id: root
    contentWidth: availableWidth
    property var info: ({models: [], current: {}, gpuMemory: 0})
    property string status: ""
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../../scripts/assistant-server").toString().replace(/^file:\/\//, ""))
    readonly property string running: AssistService.localModelName

    function refresh() {
        if (!Assistant.modelFolder) return;
        lister.command = [script, "models", Assistant.modelFolder];
        lister.running = false;
        lister.running = true;
    }
    function use(model) {
        status = "Switching to " + model.name + "…";
        switcher.command = [script, "use", AssistService.serverUnit, model.path, model.projector];
        switcher.running = true;
    }
    // The Alvarium Muse gadget's state, as scripts/muse-gadget status prints it.
    property string museStatus: ""
    readonly property string museScript: decodeURIComponent(Qt.resolvedUrl("../../scripts/muse-gadget").toString().replace(/^file:\/\//, ""))
    function checkMuse() { museCheck.running = false; museCheck.running = true; }
    function gigabytes(bytes) { return (bytes / 1073741824).toFixed(1) + " GB"; }
    Component.onCompleted: { refresh(); checkMuse(); }
    Connections { target: Assistant; function onModelFolderChanged() { root.refresh(); } }
    Process {
        id: museCheck
        command: [root.museScript, "status"]
        stdout: StdioCollector { onStreamFinished: root.museStatus = text.trim() }
        stderr: StdioCollector { onStreamFinished: if (text.trim().length) root.museStatus = text.trim() }
    }
    Process {
        id: lister
        stdout: StdioCollector { onStreamFinished: { try { root.info = JSON.parse(text); } catch (error) {} } }
    }
    Process {
        id: switcher
        stderr: StdioCollector { id: switchErrors }
        onExited: exitCode => {
            root.status = exitCode === 0 ? "Restarting the model server; the next message loads it." : "Couldn't switch: " + switchErrors.text.trim();
            root.refresh();
        }
    }

    ColumnLayout {
        width: Math.min(root.availableWidth - Units.dp(48), Units.dp(760))
        x: (root.availableWidth - width) / 2
        spacing: Spacing.space200
        Item { Layout.preferredHeight: Units.dp(8) }
        UI.TypeText { text: "Model"; typescale: Typography.headline.small; color: Colors.onSurface }

        // Where answers come from: the model on this computer, or Muse.
        Repeater {
            model: [
                {backend: "local", title: "This computer", text: "The local model below. Private: nothing leaves your computer. Characters and memory work here."},
                {backend: "muse", title: "Muse", text: "Meta's Muse, through the Alvarium Muse gadget (scripts/muse-gadget). Chats go to Meta's servers and show in the Muse app; characters and memory are off."},
            ]
            delegate: RowLayout {
                id: backendRow
                required property var modelData
                readonly property bool chosen: Assistant.backend === modelData.backend
                Layout.fillWidth: true
                spacing: Spacing.space150
                UI.MaterialIcon { icon: backendRow.chosen ? "radio_button_checked" : "radio_button_unchecked"; iconSize: Units.dp(20); color: backendRow.chosen ? Colors.primary : Colors.onSurfaceVariant }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    UI.TypeText { text: backendRow.modelData.title; typescale: Typography.label.large; color: Colors.onSurface }
                    UI.TypeText { Layout.fillWidth: true; text: backendRow.modelData.text; typescale: Typography.body.small; color: Colors.onSurfaceVariant; wrapMode: Text.WordWrap }
                }
                UI.Button {
                    objectName: "assistantBackend-" + backendRow.modelData.backend
                    variant: "tonal"
                    text: backendRow.chosen ? "In use" : "Use"
                    enabled: !backendRow.chosen
                    onClicked: { Assistant.backend = backendRow.modelData.backend; root.checkMuse(); }
                }
            }
        }
        UI.TypeText {
            visible: Assistant.usesMuse && root.museStatus.length > 0
            Layout.fillWidth: true
            text: root.museStatus
            typescale: Typography.body.small
            font.family: "monospace"
            color: Colors.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
        // "Hey Muse": a call without touching anything.
        RowLayout {
            visible: Assistant.usesMuse
            Layout.fillWidth: true
            spacing: Spacing.space150
            UI.MaterialIcon { icon: "hearing"; iconSize: Units.dp(20); color: Colors.onSurfaceVariant }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                UI.TypeText { text: "Hey Muse"; typescale: Typography.label.large; color: Colors.onSurface }
                UI.TypeText {
                    objectName: "assistantWakeWordDetail"
                    Layout.fillWidth: true
                    text: MuseCall.wakeError.length ? MuseCall.wakeError
                        : "Say \u201cHey Muse\u201d to call. It listens on this computer and sends nothing until it hears it; "
                          + "it may wake by mistake about once every two or three hours, and a call that hears nothing more hangs up after 5 seconds. "
                          + "It pauses while music or a video plays."
                    typescale: Typography.body.small
                    color: MuseCall.wakeError.length ? Colors.error : Colors.onSurfaceVariant
                    wrapMode: Text.WordWrap
                }
            }
            UI.Switch {
                objectName: "assistantWakeWord"
                checked: Assistant.museWakeWord
                onToggled: Assistant.museWakeWord = checked
            }
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: (root.running.length ? "Answering with " + root.running : "No model has answered yet")
                + " through " + AssistService.endpoint + (AssistService.serverUnit ? ", served by the " + AssistService.serverUnit + " user unit." : ".")
            typescale: Typography.body.medium
            color: Colors.onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        UI.TypeText { text: "Models"; typescale: Typography.title.medium; color: Colors.onSurface; Layout.topMargin: Spacing.space100 }
        UI.TextField {
            objectName: "assistantModelFolder"
            Layout.fillWidth: true
            label: "Models folder"
            text: Assistant.modelFolder
            onEditingFinished: Assistant.modelFolder = text.trim().replace(/^~/, Quickshell.env("HOME"))
        }
        Repeater {
            model: root.info.models
            delegate: RowLayout {
                id: modelRow
                required property var modelData
                readonly property bool chosen: root.info.current.model ? root.info.current.model === modelData.path
                    : root.running.length > 0 && modelData.name === root.running
                readonly property bool tooBig: root.info.gpuMemory > 0 && modelData.size > root.info.gpuMemory * 0.85
                Layout.fillWidth: true
                spacing: Spacing.space150
                UI.MaterialIcon { icon: modelRow.chosen ? "radio_button_checked" : "radio_button_unchecked"; iconSize: Units.dp(20); color: modelRow.chosen ? Colors.primary : Colors.onSurfaceVariant }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    UI.TypeText { Layout.fillWidth: true; text: modelRow.modelData.name; typescale: Typography.label.large; color: Colors.onSurface; elide: Text.ElideRight }
                    UI.TypeText {
                        Layout.fillWidth: true
                        text: root.gigabytes(modelRow.modelData.size) + (modelRow.modelData.projector ? " · reads images" : " · text only")
                            + (modelRow.tooBig ? " · bigger than your GPU's memory, so slow" : "")
                        typescale: Typography.body.small
                        color: modelRow.tooBig ? Colors.error : Colors.onSurfaceVariant
                        wrapMode: Text.WordWrap
                    }
                }
                UI.Button {
                    variant: "tonal"
                    text: modelRow.chosen ? "In use" : "Use"
                    enabled: !modelRow.chosen && !switcher.running && !!AssistService.serverUnit
                    onClicked: root.use(modelRow.modelData)
                }
            }
        }
        UI.TypeText {
            visible: root.status.length > 0
            Layout.fillWidth: true
            text: root.status
            typescale: Typography.body.medium
            color: Colors.onSurfaceVariant
            wrapMode: Text.WordWrap
        }

        UI.TypeText { text: "Answers"; typescale: Typography.title.medium; color: Colors.onSurface; Layout.topMargin: Spacing.space200 }
        UI.SettingsRow {
            title: "Think before answering"
            description: "Reasoning models such as Qwen work it through first: better at hard questions, much slower."
            UI.Switch { checked: Assistant.thinking; onToggled: Assistant.thinking = checked; Accessible.name: "Think before answering" }
        }
        UI.SettingsRow {
            title: "Creativity"
            description: Assistant.temperature.toFixed(2) + (Assistant.temperature < 0.5 ? " · focused and consistent" : Assistant.temperature > 0.95 ? " · loose and varied" : " · balanced")
            UI.Slider {
                Layout.preferredWidth: Units.dp(220)
                from: 0.1; to: 1.5; stepSize: 0.05
                value: Assistant.temperature
                onMoved: Assistant.temperature = Math.round(value * 100) / 100
                Accessible.name: "Creativity"
            }
        }
        UI.SettingsRow {
            title: "Longest reply"
            description: "About " + Math.round(Assistant.maxTokens * 0.75) + " words"
            UI.Slider {
                Layout.preferredWidth: Units.dp(220)
                from: 150; to: 2000; stepSize: 50
                value: Assistant.maxTokens
                onMoved: Assistant.maxTokens = value
                Accessible.name: "Longest reply"
            }
        }
        UI.SettingsRow {
            title: "Your name"
            description: "What the assistant and characters call you."
            UI.TextField {
                Layout.preferredWidth: Units.dp(220)
                text: Assistant.name
                onEditingFinished: Assistant.userName = text.trim()
                Accessible.name: "Your name"
            }
        }
        UI.TypeText { text: "Server"; typescale: Typography.title.medium; color: Colors.onSurface; Layout.topMargin: Spacing.space200 }
        UI.TextField {
            Layout.fillWidth: true
            label: "Endpoint (OpenAI-compatible)"
            text: AssistService.endpoint
            onEditingFinished: ShellSettings.set("assist", "endpoint", text.trim())
        }
        UI.TextField {
            Layout.fillWidth: true
            label: "Server unit (started when needed; empty never starts one)"
            text: AssistService.serverUnit
            onEditingFinished: ShellSettings.set("assist", "serverUnit", text.trim())
        }
        Item { Layout.preferredHeight: Units.dp(24) }
    }
}
