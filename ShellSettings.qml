pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "assets/shapes"

Scope {
    id: root
    property var values: ({})
    property var defaults: ({})
    property string status: ""
    property bool loaded: false
    readonly property var targets: ({notifications: NotificationCenter, quickSettings: QuickSettingsStyle, colors: ColorSettings, shelf: ShelfStyle,
        icons: WindowIconOverrides, lockscreen: LockScreenStyle, display: NightLight, motion: Motion, typography: Units,
        weather: Weather, desktop: DesktopStyle, sounds: SystemSounds, idle: IdleControl, assist: AssistService, pointer: MagicPointerState,
        experimental: ExperimentalFeatures})
    readonly property var keys: ({
        notifications: ["doNotDisturb"],
        quickSettings: ["tileOrder"],
        display: ["enabled", "strength"],
        motion: ["reducedMotion", "scheme"],
        typography: ["fontScale"],
        colors: ["workspaceColors", "customTheme", "source", "seedColor", "mode", "variant", "contrast"],
        shelf: ["opacity", "iconSpacing"],
        icons: ["activeShape", "iconFillRatio"],
        lockscreen: ["clockScale", "clockFont", "userName", "userImage", "userImageShape", "userImageRotationDuration",
            "screensaverAlbum", "screensaverFolder", "screensaverPhotoDuration", "autoLockDelay"],
        weather: ["location", "units"],
        desktop: ["widgets"],
        sounds: ["controls", "notifications", "volume"],
        idle: ["screenOffDelay"],
        assist: ["endpoint", "model", "serverUnit", "serverIdleStop"],
        pointer: ["introSeen"],
        experimental: ["enabled"]
    })
    function initialise() {
        if (loaded) return;
        const baseline = {};
        for (const group of Object.keys(keys)) {
            baseline[group] = {};
            for (const key of keys[group]) baseline[group][key] = targets[group][key];
        }
        defaults = baseline;
        loaded = true;
        preferences.reload();
    }
    Component.onCompleted: initialise()
    function apply(data) {
        for (const group of Object.keys(keys)) {
            for (const key of keys[group]) {
                const saved = data[group]?.[key] ?? defaults[group][key];
                targets[group][key] = key === "userImageShape" || key === "activeShape"
                    ? (ShapeGeometry.aliases[saved] ?? saved) : saved;
            }
        }
        values = data;
    }
    // Changes made before settings.json has been read wait for it, so they
    // merge into the saved settings instead of replacing them.
    property bool fileRead: false
    property var pendingChanges: []
    function readComplete(data) {
        if (data) apply(data);
        fileRead = true;
        const changes = pendingChanges;
        pendingChanges = [];
        for (const change of changes) set(change[0], change[1], change[2]);
    }
    function set(group, key, value) {
        if (!keys[group]?.includes(key)) return;
        if (!fileRead) {
            pendingChanges = pendingChanges.concat([[group, key, value]]);
            targets[group][key] = value;
            return;
        }
        const next = JSON.parse(JSON.stringify(values));
        next[group] = Object.assign({}, next[group] || {});
        next[group][key] = value;
        targets[group][key] = value;
        values = next;
        status = "Saving…";
        saveDelay.restart();
    }
    function reset() { apply({}); status = "Saving…"; saveDelay.restart(); }
    FileView {
        id: preferences
        path: decodeURIComponent(Qt.resolvedUrl("settings.json").toString().replace(/^file:\/\//, ""))
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: if (root.loaded && !root.fileRead) root.readComplete(null)
        onLoaded: {
            if (root.loaded && !root.fileRead) {
                let data = {};
                try { data = JSON.parse(text()); }
                catch (error) { root.status = "Could not read saved settings."; }
                root.readComplete(data);
                return;
            }
            // A completed older write must not overwrite newer slider changes.
            if (!root.loaded || writer.running || saveDelay.running) return;
            try { root.apply(JSON.parse(text())); }
            catch (error) { root.status = "Could not read saved settings."; }
        }
    }
    Timer {
        id: saveDelay
        interval: 250
        onTriggered: {
            if (writer.running) { restart(); return; }
            writer.command = ["python3", decodeURIComponent(Qt.resolvedUrl("scripts/save-settings").toString().replace(/^file:\/\//, "")), JSON.stringify(root.values)];
            writer.running = true;
        }
    }
    Process {
        id: writer
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.status = text.trim() }
        onExited: exitCode => {
            if (exitCode === 0 && !saveDelay.running) root.status = "Changes saved";
            else if (exitCode !== 0) root.status = "Could not save settings.";
        }
    }
}
