pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Your main Muse chat, the one the Muse app shows, through the Alvarium Muse
// gadget (scripts/muse-gadget history and watch). The Assistant app lists
// it as the "Muse app" chat (Assistant.museAppChat): what you type there goes
// to that chat. While Muse answers and is connected, a watcher follows the
// chat, so new messages show up as they arrive, and messages Muse sends on
// its own, like a reminder it was asked for, become notifications.
//   loading   a history read is under way
//   error     why the last read failed
//   watching  the watcher is following the chat
// From a script: quickshell ipc -p shell.qml call muse-chat refresh|state
Scope {
    id: root
    property bool loading: false
    property string error: ""
    property bool watching: false
    property bool hasMore: false
    // The newest message seq seen, so a message is only announced once.
    property int newestSeq: 0
    // Runtime tests set ALVARIUM_MUSE_OFFLINE: they never read or announce your chat.
    readonly property bool offline: Quickshell.env("ALVARIUM_MUSE_OFFLINE") === "1"
    readonly property bool wanted: Assistant.usesMuse && Assistant.museConnected && !offline
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("scripts/muse-gadget").toString().replace(/^file:\/\//, ""))
    // Kinds of message Muse writes as an answer; any other kind of message
    // from Muse (scheduled_delivery, connection_link_followup, …) it sent
    // without being asked just then.
    readonly property var replyKinds: ["message", "message_parts"]
    readonly property string facePath: MuseAvatar.hasProfile ? MuseAvatar.profilePath
        : MuseAvatar.ready ? MuseAvatar.dir + "/face-" + MuseAvatar.scheme + ".jpg" : ""

    function refresh() {
        if (!wanted) return;
        if (reader.running) { again = true; return; }
        loading = true;
        reader.running = true;
    }
    property bool again: false

    Process {
        id: reader
        command: [root.script, "history", "--limit", "80"]
        stdout: StdioCollector { id: readOut }
        onExited: {
            root.loading = false;
            let answer = {};
            try { answer = JSON.parse(readOut.text || "{}"); } catch (error) {}
            if (answer.ok) {
                root.error = "";
                root.hasMore = !!answer.has_more;
                const messages = answer.messages || [];
                if (messages.length) root.newestSeq = Math.max(root.newestSeq, messages[messages.length - 1].seq || 0);
                Assistant.adoptMuseHistory(messages);
            } else root.error = answer.error || "Couldn't read your Muse chat";
            if (root.again) { root.again = false; root.refresh(); }
        }
    }
    // Messages often come in a burst (a reply in parts): one read after.
    Timer { id: soon; interval: 1200; onTriggered: root.refresh() }

    function announce(message) {
        if (offline) return;
        if (message.role !== "assistant" || replyKinds.includes(message.kind) || !message.text) return;
        const text = message.text.length > 400 ? message.text.slice(0, 399).trim() + "…" : message.text;
        Quickshell.execDetached(["notify-send", "--app-name=Muse"].concat(facePath ? ["--icon=" + facePath] : [])
            .concat([Assistant.speakerName || "Muse", text]));
    }
    function handle(line) {
        let event;
        try { event = JSON.parse(line); } catch (error) { return; }
        if (event.event === "ready") { watching = true; refresh(); }
        else if (event.event === "error") watching = false;
        else if (event.event === "message") {
            if ((event.seq || 0) <= newestSeq) return;
            newestSeq = event.seq || newestSeq;
            announce(event);
            soon.restart();
        }
    }
    Process {
        id: watcher
        command: [root.script, "watch"]
        running: root.wanted
        stdout: SplitParser { onRead: line => root.handle(line) }
        onExited: {
            root.watching = false;
            if (root.wanted) retry.restart();
        }
    }
    // The watcher ends with Muse's connection; follow again after a while.
    Timer { id: retry; interval: 30000; onTriggered: if (root.wanted && !watcher.running) watcher.running = true }
    onWantedChanged: if (!wanted) { retry.stop(); watching = false; }

    IpcHandler {
        target: "muse-chat"
        function refresh(): void { root.refresh(); }
        function state(): string {
            return (root.watching ? "watching" : "not watching") + (root.loading ? ", loading" : "")
                + (root.error ? ", error: " + root.error : "") + ", newest " + root.newestSeq;
        }
    }
}
