pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: root
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.playbackState === MprisPlaybackState.Playing)
        ?? players.find(p => p.playbackState === MprisPlaybackState.Paused) ?? null
    property bool available: false
    property string trackTitle: ""
    property string trackArtist: ""
    property string trackAlbum: ""
    property string identity: ""
    property string artwork: ""
    // The notification shade's media card can be swiped away. It stays away
    // until another track or player comes on, or a paused track plays again.
    readonly property string trackKey: available ? identity + "\n" + trackTitle : ""
    property var dismissedKey: null
    property bool dismissedWhilePlaying: false
    readonly property bool dismissed: dismissedKey === trackKey
    function dismiss() {
        dismissedKey = trackKey;
        dismissedWhilePlaying = player?.isPlaying ?? false;
    }
    function restore() { dismissedKey = null; }
    function captureTrack() {
        if (!player) return;
        trackTitle = player.trackTitle || player.identity;
        trackArtist = player.trackArtist || "";
        trackAlbum = player.trackAlbum || "";
        identity = player.identity;
        artwork = player.trackArtUrl || "";
    }
    function updateAvailability() {
        if (player) {
            hideGrace.stop();
            available = true;
            captureTrack();
        } else if (available && !hideGrace.running) hideGrace.start();
    }
    onPlayerChanged: updateAvailability()
    Component.onCompleted: updateAvailability()
    Connections {
        target: root.player
        function onTrackTitleChanged() { root.captureTrack(); }
        function onTrackArtistChanged() { root.captureTrack(); }
        function onTrackAlbumChanged() { root.captureTrack(); }
        function onTrackArtUrlChanged() { root.captureTrack(); }
        function onIsPlayingChanged() {
            if (!root.player?.isPlaying) root.dismissedWhilePlaying = false;
            else if (root.dismissed && !root.dismissedWhilePlaying) root.restore();
        }
    }
    Timer {
        id: hideGrace
        interval: 3000
        onTriggered: {
            if (root.player) return;
            root.available = false;
            root.trackTitle = "";
            root.trackArtist = "";
            root.trackAlbum = "";
            root.identity = "";
            root.artwork = "";
        }
    }
    property var palette: ({})
    property string generatingArtwork: ""
    property string generatingStyle: ""
    readonly property string styleKey: ColorSettings.variant + ":" + ColorSettings.contrast
    readonly property var scheme: palette.schemes?.[ColorSettings.mode] ?? ({})
    readonly property color chipColor: scheme.primary_container || Colors.primaryContainer
    readonly property color chipTextColor: scheme.on_primary_container || Colors.onPrimaryContainer

    function refresh() {
        // Keep the previous artwork colors until the replacement is ready,
        // avoiding a flash through the wallpaper palette between tracks.
        if (!artwork) palette = ({});
        debounce.restart();
    }
    onArtworkChanged: refresh()
    onStyleKeyChanged: refresh()
    Timer {
        id: debounce
        interval: 150
        onTriggered: {
            if (generator.running || !root.artwork) return;
            root.generatingArtwork = root.artwork;
            root.generatingStyle = root.styleKey;
            generator.command = [decodeURIComponent(Qt.resolvedUrl("scripts/dynamic-colors").toString().replace(/^file:\/\//, "")),
                "--artwork", root.artwork, "--variant", ColorSettings.variant, "--contrast", String(ColorSettings.contrast)];
            generator.running = true;
        }
    }
    Process {
        id: generator
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.generatingArtwork !== root.artwork || root.generatingStyle !== root.styleKey) return;
                try { root.palette = JSON.parse(text); }
                catch (_) { root.palette = ({}); }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn(text.trim()) }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root.generatingArtwork === root.artwork && root.generatingStyle === root.styleKey)
                root.palette = ({});
            if (root.generatingArtwork !== root.artwork || root.generatingStyle !== root.styleKey) debounce.restart();
        }
    }
}
