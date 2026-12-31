import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI

ColumnLayout {
    id: root
    property var service: ScreenRecording
    property string mode: "screen"
    property string defaultOutput: ""
    readonly property bool canStart: root.service.state.available && !root.service.active && !root.service.busy
        && (mode === "region" ? root.service.state.regionAvailable : monitor.currentText.length > 0)
    signal startRequested(string mode, string output, bool audio, int delay, bool microphone)
    function submit() {
        if (canStart) startRequested(mode, monitor.currentText, deviceAudio.checked, 3, microphone.checked);
    }
    function reset() { mode = "screen"; deviceAudio.checked = false; microphone.checked = false; }
    spacing: Units.dp(12)

    UI.RadioButton {
        text: "Capture whole screen"
        checked: root.mode === "screen"
        onClicked: root.mode = "screen"
    }
    UI.RadioButton {
        text: "Capture region"
        checked: root.mode === "region"
        enabled: root.service.state.regionAvailable
        onClicked: root.mode = "region"
    }
    UI.ComboBox {
        id: monitor
        Layout.fillWidth: true
        visible: root.mode === "screen" && Quickshell.screens.length > 1
        model: Quickshell.screens.map(screen => screen.name)
        currentIndex: Math.max(0, Quickshell.screens.findIndex(screen => screen.name === root.defaultOutput))
        Accessible.name: "Screen to record"
    }
    UI.Checkbox {
        id: deviceAudio
        text: "Record device audio"
        enabled: root.service.state.audioAvailable
    }
    UI.Checkbox {
        id: microphone
        text: "Record microphone"
        enabled: root.service.state.microphoneAvailable ?? root.service.state.audioAvailable
    }
    UI.TypeText {
        Layout.fillWidth: true
        text: "When you're recording an app, anything displayed or played in that app is recorded. So be careful with things like passwords, payments details, messages, photos, audio and video"
        color: Colors.onSurfaceVariant
        typescale: Typography.body.small
        wrapMode: Text.WordWrap
    }
    UI.TypeText {
        Layout.fillWidth: true
        text: !root.service.state.available ? "Install wf-recorder to enable recording."
            : root.service.error || root.service.state.error || ""
        visible: text.length > 0
        color: Colors.error
        typescale: Typography.body.small
        wrapMode: Text.WordWrap
    }
}
