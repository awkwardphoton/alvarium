pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Experimental features: parts of Alvarium that ship in a release switched
// off, for people who want to try them early. Each one is listed in
// experimental/features.json and switched on in Settings › System update;
// code checks ExperimentalFeatures.isOn("id"). See docs/EXPERIMENTAL-FEATURES.md.
Scope {
    id: root
    // What the user switched on, saved by ShellSettings as experimental.enabled.
    property var enabled: ({})
    // This release's experimental features, from the registry.
    property var features: []
    // A different registry, for tests.
    property string registryPath: decodeURIComponent(Qt.resolvedUrl("experimental/features.json").toString().replace(/^file:\/\//, ""))

    function feature(id) { return root.features.find(item => item.id === id) ?? null; }
    // Only features this release still lists count, so a switch saved by an
    // older release for a feature that has since gone does nothing.
    function isOn(id) { return root.feature(id) !== null && root.enabled[id] === true; }
    function setOn(id, on) {
        if (root.feature(id) === null) return;
        const next = {};
        for (const key of Object.keys(root.enabled)) if (root.feature(key) !== null && root.enabled[key] === true) next[key] = true;
        if (on) next[id] = true;
        else delete next[id];
        ShellSettings.set("experimental", "enabled", next);
    }

    FileView {
        path: root.registryPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const list = JSON.parse(text()).features;
                root.features = Array.isArray(list) ? list.filter(item => item && typeof item.id === "string"
                    && /^[a-z0-9][a-z0-9-]{0,63}$/.test(item.id) && typeof item.name === "string") : [];
            } catch (error) {
                console.warn("Experimental features: could not read", root.registryPath, String(error));
                root.features = [];
            }
        }
        onLoadFailed: root.features = []
    }
}
