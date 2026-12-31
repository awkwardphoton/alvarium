pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Your Muse's look, from `scripts/muse-gadget avatar`, cached in
// ~/.cache/alvarium/muse-avatar: a face photo, its full-length photo, and
// short looping videos for a call (idle, connecting, working), each for a
// light and a dark background. Empty sources until it has been fetched.
// Assistant asks for a refresh while Muse is connected; it downloads again
// only when Muse says its identity changed.
Scope {
    id: root
    readonly property string dir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/alvarium/muse-avatar"
    property var manifest: ({})
    readonly property bool dark: ColorSettings.mode === "dark"
    readonly property string scheme: dark ? "dark" : "light"
    readonly property bool ready: (manifest.files ?? []).length > 0
    readonly property string name: manifest.name ?? ""
    readonly property bool videoCalls: manifest.video_call_eligible ?? false
    // Where the face sits in the call videos: a square, as fractions.
    readonly property var crop: (manifest.crop ?? {})[scheme] ?? ({x: 0.5, y: 0.35, size: 1})
    // Your own photo of it (`scripts/muse-gadget profile <image>`) comes
    // first; then the face from Muse's identity.
    readonly property string profilePath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/alvarium/muse/profile.jpg"
    property bool hasProfile: false
    property int profileVersion: 0
    readonly property string face: hasProfile ? "file://" + profilePath + "?" + profileVersion : file("face-" + scheme + ".jpg")
    readonly property string photo: file("photo-" + scheme + ".jpg")
    readonly property string callVideo: file("call-" + scheme + ".mp4")
    readonly property string connectingVideo: file("connecting-" + scheme + ".mp4")
    readonly property string workingVideo: file("working-" + scheme + ".mp4")
    property double checkedAt: 0
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("scripts/muse-gadget").toString().replace(/^file:\/\//, ""))

    function file(name) {
        return (manifest.files ?? []).includes(name) ? "file://" + dir + "/" + name : "";
    }
    // At most every six hours, unless forced.
    function refresh(force) {
        if (fetch.running || (!force && Date.now() - checkedAt < 6 * 3600 * 1000)) return;
        checkedAt = Date.now();
        fetch.command = [script, "avatar"].concat(force ? ["--force"] : []);
        fetch.running = true;
    }

    FileView {
        id: manifestFile
        path: root.dir + "/avatar.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.manifest = JSON.parse(text()); } catch (error) { root.manifest = ({}); } }
        onLoadFailed: root.manifest = ({})
    }
    // Only whether it's there matters; the Image reads the picture itself.
    FileView {
        id: profileFile
        path: root.profilePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { root.hasProfile = true; root.profileVersion++; }
        onLoadFailed: root.hasProfile = false
    }
    Process {
        id: fetch
        stdout: SplitParser { onRead: line => { try { if (JSON.parse(line).changed) manifestFile.reload(); } catch (error) {} } }
    }

    IpcHandler {
        target: "muse-avatar"
        function refresh(): void { root.refresh(true); }
        function face(): string { return root.face; }
        // After `muse-gadget profile` saves or clears your photo.
        function reloadProfile(): void { profileFile.reload(); }
    }
}
