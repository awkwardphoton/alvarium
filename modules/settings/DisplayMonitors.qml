pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

// Settings > Display: a card per monitor. A change applies straight away and
// asks to be kept; it goes back by itself after `confirmSeconds` so a picture
// the screen cannot show fixes itself. Kept settings are remembered per
// monitor by scripts/display and survive Hyprland restarts.
ColumnLayout {
    id: root
    property bool active: false
    property int confirmSeconds: 15
    property var monitors: []
    property string error: ""
    property var previous: null
    property var pending: null
    property string busyName: ""
    property int secondsLeft: 0
    readonly property bool confirming: pending !== null && previous !== null && busyName === ""
    property string helper: decodeURIComponent(Qt.resolvedUrl("../../scripts/display").toString().replace(/^file:\/\//, ""))
    spacing: Spacing.space300
    Layout.fillWidth: true
    onActiveChanged: if (active && ready) refresh()
    property bool ready: false
    Component.onCompleted: { ready = true; if (active) refresh(); }

    function refresh() {
        if (listJob.running) return;
        listJob.command = ["python3", helper, "list"];
        listJob.running = true;
    }
    function settingsOf(monitor) {
        return {name: monitor.name, mode: monitor.mode, scale: monitor.scale, transform: monitor.transform};
    }
    // Apply a change; confirm asks the person to keep it.
    function change(settings, confirm) {
        if (busyName !== "") return;
        const monitor = monitors.find(item => item.name === settings.name);
        if (!monitor) return;
        error = "";
        previous = confirm ? settingsOf(monitor) : null;
        pending = confirm ? settings : null;
        busyName = settings.name;
        applyJob.createObject(root, {command: ["python3", helper, "apply", JSON.stringify(settings)]});
    }
    function keep() {
        if (!pending) return;
        saveJob.command = ["python3", helper, "save", JSON.stringify(pending)];
        saveJob.running = true;
        pending = null; previous = null;
        closeConfirm();
    }
    function revert() {
        if (!previous) return;
        const back = previous;
        pending = null; previous = null;
        closeConfirm();
        change(back, false);
    }
    // Closing the dialog counts as its answer: otherwise it reports "rejected"
    // when its exit animation ends, which would undo a change made meanwhile.
    function closeConfirm() {
        confirmDialog.outcomeDelivered = true;
        confirmDialog.close();
    }
    function replace(monitor) {
        monitors = monitors.map(item => item.name === monitor.name ? monitor : item);
    }
    function parse(text) {
        try { return JSON.parse(text); } catch (_) { return {error: "Could not read the display settings."}; }
    }

    Process {
        id: listJob
        stdout: StdioCollector {
            onStreamFinished: {
                const result = root.parse(text);
                if (result.error) root.error = result.error;
                else root.monitors = result.monitors;
            }
        }
    }
    // A fresh Process per apply: a reused one started again just as it stops
    // can lose the new run's output, leaving the card waiting for ever.
    Component {
        id: applyJob
        Process {
            id: job
            running: true
            onExited: Qt.callLater(job.destroy)
            stdout: StdioCollector { onStreamFinished: root.applied(text) }
        }
    }
    function applied(text) {
        const result = parse(text);
        busyName = "";
        if (result.error) {
            error = result.error;
            pending = null; previous = null;
            refresh();
            return;
        }
        replace(result.monitor);
        if (pending) {
            secondsLeft = confirmSeconds;
            countdown.restart();
            confirmDialog.open();
        }
    }
    Process {
        id: saveJob
        stdout: StdioCollector {
            onStreamFinished: {
                const result = root.parse(text);
                if (result.error) root.error = result.error;
                else root.replace(result.monitor);
            }
        }
    }
    Timer {
        id: countdown
        interval: 1000
        repeat: true
        running: false
        onTriggered: {
            if (!root.confirming) { stop(); return; }
            root.secondsLeft -= 1;
            if (root.secondsLeft <= 0) { stop(); root.revert(); }
        }
    }

    UI.Reveal {
        Layout.fillWidth: true
        Layout.preferredHeight: shown ? errorText.implicitHeight : 0
        shown: root.error.length > 0
        UI.TypeText {
            id: errorText
            objectName: "displayError"
            width: parent.width
            text: root.error
            color: UI.Theme.error
            typescale: Typography.body.medium
            wrapMode: Text.WordWrap
        }
    }
    Repeater {
        model: root.monitors
        delegate: DisplayMonitorCard {
            required property var modelData
            monitor: modelData
            busy: root.busyName === modelData.name || root.confirming
            onChangeRequested: settings => root.change(settings, true)
        }
    }
    UI.Dialog {
        id: confirmDialog
        objectName: "displayConfirm"
        symbol: "display_settings"
        title: "Keep these display settings?"
        supportingText: "Going back to the previous settings in " + root.secondsLeft + (root.secondsLeft === 1 ? " second." : " seconds.")
        acceptText: "Keep"
        rejectText: "Go back"
        onAccepted: root.keep()
        onRejected: root.revert()
    }
}
