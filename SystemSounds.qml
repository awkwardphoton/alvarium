pragma Singleton
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

// Alvarium's own sounds, built from the sound tokens into assets/sounds. Controls
// click and switches flip; notifications chime. Each kind can be turned off in
// Settings (settings sounds.*), and every Alvarium app reads the same file, so
// they all follow it.
Scope {
    id: root
    property bool controls: true
    property bool notifications: true
    property real volume: 1
    // Tests turn every sound off (ALVARIUM_QUIET=1); lastPlayed still says what
    // would have played.
    property bool muted: Quickshell.env("ALVARIUM_QUIET") === "1"
    property string lastPlayed: ""
    readonly property var names: ["button-pressed", "switch-on", "switch-off", "notification-standard", "notification-low", "timer-start", "timer-complete"]
    readonly property string cache: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/alvarium/sounds"
    property bool ready: false
    property var effects: ({})

    function play(name) {
        lastPlayed = name;
        const effect = effects[name];
        if (muted || !ready || !effect) return;
        effect.stop();
        effect.play();
    }
    function click() { if (controls) play("button-pressed"); }
    function toggled(on) { if (controls) play(on ? "switch-on" : "switch-off"); }
    function notify(urgent) { if (notifications) play(urgent ? "notification-standard" : "notification-low"); }

    // SoundEffect plays only WAV, so the built sounds are converted once.
    Process {
        running: true
        command: [decodeURIComponent(Qt.resolvedUrl("scripts/sound-cache").toString().replace(/^file:\/\//, "")), root.cache]
        onExited: code => root.ready = code === 0
    }
    Instantiator {
        model: root.names
        delegate: SoundEffect {
            required property string modelData
            source: root.ready ? "file://" + root.cache + "/" + modelData + ".wav" : ""
            volume: root.volume
        }
        onObjectAdded: (index, object) => {
            const next = Object.assign({}, root.effects);
            next[root.names[index]] = object;
            root.effects = next;
        }
    }
    FileView {
        path: decodeURIComponent(Qt.resolvedUrl("settings.json").toString().replace(/^file:\/\//, ""))
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let saved = {};
            try { saved = JSON.parse(text()).sounds ?? {}; } catch (error) {}
            root.controls = saved.controls ?? true;
            root.notifications = saved.notifications ?? true;
            root.volume = saved.volume ?? 1;
        }
    }
}
