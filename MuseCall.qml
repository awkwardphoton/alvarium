pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// A live call with your Muse, through the Alvarium Muse gadget
// (scripts/muse-gadget call), on the default microphone and speakers (or
// the Bluetooth headset whose microphone it is).
//   state     idle, waiting, connecting, listening, thinking, speaking, ended or error
//   waiting   "Hey Muse" is on (Assistant.museWakeWord): the gadget listens on
//             this computer, sending nothing, and a wake becomes a voice call
//   video     a video call: Muse's newest video frame is the JPEG at
//             videoFrames. Nothing of yours is sent but the microphone.
//   muted     your microphone sends silence
//   caption   what Muse is saying in its current reply (voice calls)
//   message   why it ended or failed
// From a script: quickshell ipc -p shell.qml call muse-call start|startVideo|hangUp|toggle|toggleMute|switchMode|minimise|expand|state|wakeWord|wakeState
Scope {
    id: root
    property string state: "idle"
    property string caption: ""
    property string message: ""
    property string lastError: ""
    property bool video: false
    property bool muted: false
    property string videoFrames: ""
    // When the call connected, for the time on the call screen.
    property double connectedAt: 0
    property double now: Date.now()
    // A voice call switching to video or back hangs up and calls again.
    property bool switching: false
    // The call window (modules/bar/MuseCallWindow.qml) is put away, leaving
    // the floating call bar (MuseCallBar.qml).
    property bool minimised: false
    readonly property bool active: ["connecting", "listening", "thinking", "speaking"].includes(state)
    // Shown once a call is over, until dismissed or another starts.
    readonly property bool shown: state !== "idle" && state !== "waiting"

    // ── Hey Muse ──
    // Listening for the wake word whenever it's on and Muse is reachable,
    // and no call is going. It pauses while music or a video plays: on a
    // Bluetooth headset's microphone, listening holds the headset in its
    // phone-quality profile, and it goes back to high quality once stopped.
    readonly property bool mediaPlaying: !!NowPlaying.player?.isPlaying
    readonly property bool wakeWanted: Assistant.museWakeWord && Assistant.usesMuse && Assistant.museConnected && !mediaPlaying
    readonly property bool waiting: state === "waiting"
    // Why the listener couldn't start; it tries again after a minute.
    property string wakeError: ""
    // A call asked for while the listener had the microphone.
    property string pendingStart: ""
    onWakeWantedChanged: {
        wakeError = "";
        if (!wakeWanted && waiting) call.signal(15);
    }
    function listen() {
        if (!wakeWanted || call.running || state !== "idle") return;
        video = false;
        connectedAt = 0;
        state = "waiting";
        call.command = [script, "call", "--wake-word"];
        call.running = true;
    }
    onShownChanged: if (!shown) minimised = false
    readonly property string elapsed: {
        if (!connectedAt) return "";
        const seconds = Math.max(0, Math.floor((now - connectedAt) / 1000));
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }
    // The assist state the orb shows for the call.
    readonly property string assistState: ({connecting: "thinking", listening: "listening", thinking: "thinking",
        speaking: "generating", ended: "done", error: "error"})[state] ?? "idle"
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("scripts/muse-gadget").toString().replace(/^file:\/\//, ""))

    function start(withVideo) {
        if (waiting && call.running) {
            // The listener gives up the microphone first.
            pendingStart = withVideo ? "video" : "voice";
            call.signal(15);
            return;
        }
        if (active || call.running) return;
        video = !!withVideo;
        caption = "";
        message = "";
        lastError = "";
        videoFrames = "";
        muted = false;
        connectedAt = 0;
        state = "connecting";
        call.command = [script, "call"].concat(video ? ["--video"] : []);
        call.running = true;
    }
    function startVideo() { start(true); }
    function minimise() { if (shown) minimised = true; }
    function expand() { minimised = false; }
    // SIGTERM: the gadget ends the call with Muse before it exits.
    function hangUp() {
        switching = false;
        if (call.running) call.signal(15);
        else if (state !== "idle") state = "idle";
    }
    function toggle() { if (active) hangUp(); else start(false); }
    function dismiss() { if (!active) state = "idle"; }
    function toggleMute() { if (call.running) call.write(muted ? "unmute\n" : "mute\n"); }
    // Voice to video or back: Muse's calls are one or the other, so this
    // ends the call and makes the other kind.
    function switchMode() {
        if (!active) return;
        switching = true;
        call.signal(15);
    }

    function handle(line) {
        let event;
        try { event = JSON.parse(line); } catch (error) { return; }
        if (waiting && event.event !== "woke") {
            // The listener stopped, or couldn't start: no call screen for that.
            if (event.event === "error") wakeError = event.message || "Hey Muse couldn't start";
            return;
        }
        if (event.event === "woke") {
            caption = ""; message = ""; lastError = ""; videoFrames = "";
            muted = false; connectedAt = 0;
            state = "connecting";
        }
        else if (event.event === "state") {
            state = event.state;
            if (state !== "connecting" && !connectedAt) connectedAt = Date.now();
        }
        else if (event.event === "caption") caption = event.text;
        else if (event.event === "video") videoFrames = event.frames || "";
        else if (event.event === "muted") muted = !!event.muted;
        // A false wake that heard nothing more just goes back to listening.
        else if (event.event === "ended" && event.reason === "no_speech") state = "idle";
        else if (event.event === "ended") { state = "ended"; message = event.reason || ""; }
        else if (event.event === "error") { state = "error"; message = event.message || "The call failed"; }
    }

    Process {
        id: call
        command: [root.script, "call"]
        stdinEnabled: true
        stdout: SplitParser { onRead: line => root.handle(line) }
        // The last thing it said on stderr, for a call that dies without
        // saying why (never a line that could hold credentials).
        stderr: SplitParser { onRead: line => { if (line.trim().length && !/authori[sz]ation|token|bearer/i.test(line)) root.lastError = line.trim().slice(0, 200); } }
        onExited: (exitCode) => {
            root.videoFrames = "";
            if (root.waiting) {
                root.state = "idle";
                if (exitCode !== 0 && !root.wakeError.length) root.wakeError = root.lastError || "Hey Muse stopped (exit " + exitCode + ")";
                if (root.pendingStart.length) {
                    const kind = root.pendingStart;
                    root.pendingStart = "";
                    root.start(kind === "video");
                }
                return;
            }
            if (root.switching) {
                root.switching = false;
                root.state = "idle";
                root.start(!root.video);
                return;
            }
            if (root.active) {
                root.state = exitCode === 0 ? "ended" : "error";
                if (!root.message.length) root.message = exitCode === 0 ? "" : "The call stopped unexpectedly"
                    + (exitCode === 139 ? " (the audio system crashed)" : root.lastError.length ? ": " + root.lastError : " (exit " + exitCode + ")");
            }
            if (root.state === "ended") endedFade.restart();
        }
    }
    // A call that ended normally clears itself after a moment.
    Timer { id: endedFade; interval: 2500; onTriggered: if (root.state === "ended") root.state = "idle" }
    Timer { interval: 1000; repeat: true; running: root.active; onTriggered: root.now = Date.now() }
    // Back to listening a moment after a call is put away, or a minute
    // after the listener failed.
    Timer {
        interval: root.wakeError.length ? 60000 : 1500
        running: root.wakeWanted && root.state === "idle" && !call.running
        onTriggered: { root.wakeError = ""; root.listen(); }
    }

    IpcHandler {
        target: "muse-call"
        function start(): void { root.start(false); }
        function startVideo(): void { root.start(true); }
        function hangUp(): void { root.hangUp(); }
        function toggle(): void { root.toggle(); }
        function toggleMute(): void { root.toggleMute(); }
        function switchMode(): void { root.switchMode(); }
        function minimise(): void { root.minimise(); }
        function expand(): void { root.expand(); }
        function state(): string { return root.state + (root.video ? " video" : "") + (root.muted ? " muted" : ""); }
        // Whether Hey Muse is listening, and if not, why.
        function wakeState(): string {
            if (!Assistant.museWakeWord) return "off";
            if (root.waiting) return "listening";
            if (!Assistant.usesMuse) return "paused: answers come from this computer";
            if (!Assistant.museConnected) return "paused: Muse isn't connected";
            if (root.mediaPlaying) return "paused: media is playing";
            if (root.wakeError.length) return "error: " + root.wakeError;
            return root.state === "idle" ? "starting" : "paused: on a call";
        }
        function wakeWord(): string { Assistant.museWakeWord = !Assistant.museWakeWord; return Assistant.museWakeWord ? "on" : "off"; }
    }
}
