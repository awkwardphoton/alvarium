import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../.."

// What other devices may ask of this desktop, through the Alvarium Muse gadget
// (scripts/muse-gadget): read the notifications, see and control what's
// playing. Each answer is JSON. Nothing here runs commands or touches files.
//   quickshell ipc -p shell.qml call remote notifications
//   quickshell ipc -p shell.qml call remote nowPlaying
//   quickshell ipc -p shell.qml call remote media play-pause|play|pause|next|previous
Scope {
    id: root
    // The playing player, else the first there is (a paused one can be resumed).
    readonly property var player: NowPlaying.player ?? (NowPlaying.players.length ? NowPlaying.players[0] : null)

    function describe(player) {
        if (!player) return {available: false};
        return {available: true, player: player.identity || "", playing: player.playbackState === MprisPlaybackState.Playing,
            title: player.trackTitle || "", artist: player.trackArtist || "", album: player.trackAlbum || ""};
    }

    IpcHandler {
        target: "remote"
        function notifications(): string { return JSON.stringify(Assistant.notificationLines()); }
        function nowPlaying(): string { return JSON.stringify(root.describe(root.player)); }
        function media(action: string): string {
            const player = root.player;
            if (!player) return JSON.stringify({ok: false, error: "Nothing is playing"});
            if (action === "play-pause") player.togglePlaying();
            else if (action === "play") player.play();
            else if (action === "pause") player.pause();
            else if (action === "next" && player.canGoNext) player.next();
            else if (action === "previous" && player.canGoPrevious) player.previous();
            else return JSON.stringify({ok: false, error: "Can't " + action + " here"});
            return JSON.stringify({ok: true});
        }
    }
}
