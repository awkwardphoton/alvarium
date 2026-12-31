pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
    id: root
    readonly property string python: decodeURIComponent(Qt.resolvedUrl('.venv-cast/bin/python').toString().replace(/^file:\/\//, ''))
    readonly property string controller: decodeURIComponent(Qt.resolvedUrl('scripts/cast-desktop').toString().replace(/^file:\/\//, ''))
    property var devices: []
    property var state: ({phase: 'idle', device: '', error: ''})
    property string error: ''
    readonly property bool active: state.phase !== 'idle'
    readonly property bool scanning: scanProcess.running
    function scan() {
        if (scanning) return;
        error = '';
        scanProcess.exec([python, controller, 'scan']);
    }
    function refresh() { if (!statusProcess.running) statusProcess.exec([python, controller, 'status']); }
    function start(device, output, audio = true, castOnly = false) {
        if (active || commandProcess.running) return;
        error = '';
        const args = [python, controller, 'start', '--device', device.id, '--name', device.name, '--output', output];
        if (!audio) args.push('--no-audio');
        if (audio && castOnly) args.push('--cast-only');
        commandProcess.exec(args);
    }
    function stop() { if (!commandProcess.running) commandProcess.exec([python, controller, 'stop']); }
    property Process scanProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    root.devices = result.devices || [];
                    root.error = result.error || '';
                } catch (e) { root.error = 'Could not discover casting devices.'; }
            }
        }
        onExited: (code, status) => { if (code !== 0) root.error = 'Casting backend unavailable. Check the local casting environment.'; }
    }
    property Process statusProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    if (result.phase) root.state = result;
                    else root.error = result.error || 'Could not contact the casting service.';
                } catch (e) { root.error = 'Could not contact the casting service.'; }
            }
        }
    }
    property Process commandProcess: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    if (result.error) root.error = result.error;
                    else root.state = result;
                } catch (e) { root.error = 'Could not contact the casting service.'; }
                root.refresh();
            }
        }
    }
    property Timer polling: Timer { interval: 1000; running: root.active; repeat: true; onTriggered: root.refresh() }
    Component.onCompleted: refresh()
}
