pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Lyrics for whatever NowPlaying is playing, from LRCLIB via scripts/lyrics,
// and the line being sung now. Chromium (YouTube Music) only reports its
// position now and then, so the position is interpolated from the last report
// and resynced whenever the player reports a jump (a seek).
Scope {
    id: root
    // The floating viewer (modules/lyrics/LyricsWindow.qml) shows while this is true.
    property bool viewerOpen: false
    function toggle() { viewerOpen = !viewerOpen; }
    // Tests turn this off so setting a fake track asks LRCLIB nothing.
    property bool autoLoad: true

    // Tests set this to null and drive the clock with sync().
    property var player: NowPlaying.player ?? null
    readonly property bool hasTrack: NowPlaying.available && NowPlaying.trackTitle !== ""
    readonly property string trackKey: hasTrack ? NowPlaying.trackTitle + "\n" + NowPlaying.trackArtist : ""

    // "idle" (nothing asked for), "loading", "found", "missing" or "error".
    property string status: "idle"
    property string loadedKey: ""
    property bool synced: false
    property bool instrumental: false
    property var lines: [] // [{time_ms, text}] in time order
    property string plain: ""
    property string error: ""

    // Playback clock, in milliseconds.
    property real anchorMs: 0
    property real anchorAt: 0
    property bool playing: false
    property real positionMs: 0
    // Lines light up a moment early so they read as on time.
    property int leadMs: 200
    readonly property int currentIndex: indexAt(positionMs + leadMs)

    // Last line starting at or before `ms`; -1 before the first.
    function indexAt(ms) {
        if (!synced || lines.length === 0) return -1;
        let low = 0, high = lines.length - 1, found = -1;
        while (low <= high) {
            const middle = (low + high) >> 1;
            if (lines[middle].time_ms <= ms) { found = middle; low = middle + 1; }
            else high = middle - 1;
        }
        return found;
    }
    function now() { return Date.now(); }
    readonly property bool canSeek: !!player && !!player.canSeek && !!player.positionSupported
    // Play from `ms`: tell the player, and move the clock now rather than
    // waiting for the player to report back.
    function seek(ms) {
        if (!canSeek) return;
        player.position = Math.max(0, ms) / 1000;
        sync(ms, playing);
    }
    // Take a fresh position report.
    function sync(ms, isPlaying) {
        anchorMs = Math.max(0, ms);
        anchorAt = now();
        playing = isPlaying;
        positionMs = anchorMs;
    }
    function tick() {
        positionMs = playing ? anchorMs + (now() - anchorAt) : anchorMs;
    }
    function readPlayer() {
        if (!player) return;
        const reported = (player.positionSupported ? player.position : 0) * 1000;
        const isPlaying = player.isPlaying;
        // A jump (a seek) or a play/pause takes the report as it is; small
        // differences ease the interpolated clock toward it so it never stutters.
        const expected = playing ? anchorMs + (now() - anchorAt) : anchorMs;
        if (isPlaying !== playing || Math.abs(reported - expected) > 600) sync(reported, isPlaying);
        else sync(expected + (reported - expected) * 0.3, isPlaying);
    }
    function setLyrics(result, key) {
        loadedKey = key ?? trackKey;
        synced = !!result.synced;
        instrumental = !!result.instrumental;
        lines = result.lines ?? [];
        plain = result.plain ?? "";
        error = result.error ?? "";
        status = result.ok ? "found" : result.error ? "error" : "missing";
    }
    function clear() {
        loadedKey = "";
        synced = false;
        instrumental = false;
        lines = [];
        plain = "";
        error = "";
        status = "idle";
    }
    // Fetch lyrics for the current track, unless they are loaded already.
    function load(force) {
        if (!autoLoad || !hasTrack || !viewerOpen) return;
        if (!force && loadedKey === trackKey && status !== "error") return;
        lookupDelay.restart();
    }
    function reload() { load(true); }

    onTrackKeyChanged: {
        if (trackKey !== loadedKey) clear();
        if (player) sync(0, player.isPlaying);
        load(false);
    }
    onViewerOpenChanged: if (viewerOpen) { readPlayer(); load(false); }

    // Interpolate while the viewer is showing synced lyrics.
    FrameAnimation {
        running: root.viewerOpen && root.playing && root.synced
        onTriggered: root.tick()
    }
    // Ask the player for its real position once a second.
    Timer {
        interval: 1000
        repeat: true
        running: root.viewerOpen && !!root.player && root.synced
        // positionChanged() makes Quickshell re-read it; onPositionChanged below takes it.
        onTriggered: root.player.positionChanged()
    }
    Connections {
        target: root.player ?? null
        // Quickshell reports seeks (and Chromium's own occasional updates) here.
        function onPositionChanged() { root.readPlayer(); }
        function onIsPlayingChanged() { root.readPlayer(); }
        function onLengthChanged() {
            // Chromium can publish the length after the title; a miss without
            // the length might be found with it.
            if (root.status === "missing" && root.loadedKey === root.trackKey) root.load(true);
        }
    }

    // Chromium changes title, artist and length one by one; let them settle.
    Timer {
        id: lookupDelay
        interval: 400
        onTriggered: {
            if (!root.hasTrack) return;
            if (lookup.running) { lookup.pendingKey = root.trackKey; return; }
            root.start();
        }
    }
    function start() {
        const length = player?.lengthSupported ? player.length : 0;
        lookup.key = trackKey;
        lookup.pendingKey = "";
        lookup.command = [decodeURIComponent(Qt.resolvedUrl("scripts/lyrics").toString().replace(/^file:\/\//, "")),
            "--title", NowPlaying.trackTitle, "--artist", NowPlaying.trackArtist, "--album", NowPlaying.trackAlbum,
            "--duration", String(length > 0 ? Math.round(length) : 0)];
        if (loadedKey !== trackKey) status = "loading";
        lookup.running = true;
    }
    Process {
        id: lookup
        property string key: ""
        property string pendingKey: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (lookup.key !== root.trackKey) return;
                try { root.setLyrics(JSON.parse(text), lookup.key); }
                catch (error) { root.setLyrics({ok: false, error: String(error)}, lookup.key); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("Lyrics:", text.trim()) }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && lookup.key === root.trackKey && root.status === "loading")
                root.setLyrics({ok: false, error: "scripts/lyrics exited with " + exitCode}, lookup.key);
            if (lookup.pendingKey && lookup.pendingKey === root.trackKey && root.loadedKey !== root.trackKey) root.start();
        }
    }

    IpcHandler {
        target: "lyrics"
        function toggle(): void { root.toggle(); }
        function open(): void { root.viewerOpen = true; }
        function close(): void { root.viewerOpen = false; }
        function reload(): void { root.reload(); }
        function status(): string {
            const line = root.lines[root.currentIndex];
            return JSON.stringify({open: root.viewerOpen, status: root.status, synced: root.synced,
                track: root.trackKey, lines: root.lines.length, positionMs: Math.round(root.positionMs),
                currentIndex: root.currentIndex, current: line ? line.text : null,
                playerMs: root.player?.positionSupported ? Math.round(root.player.position * 1000) : null});
        }
    }
}
