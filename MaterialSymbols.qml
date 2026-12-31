pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property real fill: 1
    property int weight: 400
    property real grade: 0
    property real opticalSize: 24
    readonly property var axes: normalized({ "FILL": root.fill, "wght": root.weight,
        "GRAD": root.grade, "opsz": root.opticalSize })
    property var fontUrls: ({})
    property var pending: []
    property string currentKey: ""
    function normalized(values) {
        function clamp(value, low, high, fallback) { return Number.isFinite(Number(value)) ? Math.max(low, Math.min(high, Number(value))) : fallback; }
        return {FILL: clamp(values.FILL, 0, 1, 1), wght: clamp(values.wght, 100, 700, 400),
            GRAD: clamp(values.GRAD, -50, 200, 0), opsz: clamp(values.opsz, 20, 48, 24)};
    }
    function keyFor(axes) { return [axes.FILL, axes.wght, axes.GRAD, axes.opsz].join("/"); }
    function request(axes) {
        const key = keyFor(axes);
        if (fontUrls[key] || currentKey === key || pending.some(item => keyFor(item) === key)) return;
        pending = pending.concat([axes]);
        generateDelay.restart();
    }
    function generateNext() {
        if (generator.running || pending.length === 0) return;
        const next = pending[0];
        pending = pending.slice(1);
        currentKey = keyFor(next);
        generator.exec([decodeURIComponent(Qt.resolvedUrl(".venv-icons/bin/python").toString().replace(/^file:\/\//, "")),
            decodeURIComponent(Qt.resolvedUrl("scripts/material-font-instance").toString().replace(/^file:\/\//, "")), JSON.stringify(next)]);
    }
    onAxesChanged: request(axes)
    Component.onCompleted: request(axes)
    Timer { id: generateDelay; interval: Motion.durationShort1; onTriggered: root.generateNext() }
    Process {
        id: generator
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    root.fontUrls = Object.assign({}, root.fontUrls, {[result.key]: result.path});
                } catch (_) { console.warn("Could not load Material font instance"); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Material font:", text.trim()); }
        onExited: { root.currentKey = ""; generateDelay.restart(); }
    }
    readonly property FontLoader fontLoader: FontLoader {
        source: root.fontUrls[root.keyFor(root.axes)] || "assets/fonts/MaterialSymbolsOutlined.ttf"
    }
    readonly property bool ready: fontLoader.status === FontLoader.Ready
    readonly property string family: fontLoader.name
}
