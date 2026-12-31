pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Talks to a local OpenAI-compatible model server, KoboldCpp by default, via
// scripts/assist-request, and reports each request as an assist state that
// the components in components/assist bind to directly:
//   thinking    sent, or the model is reasoning
//   generating  answer text is arriving in `text` (a model that turns out
//               to have been drafting goes back to thinking)
//   done        the answer is complete
//   error       it failed; `errorMessage` says why
Scope {
    id: root
    property string endpoint: "http://127.0.0.1:5002/v1"
    // Empty uses the first model the server lists.
    property string model: ""
    // The systemd user unit that serves the endpoint. When the server is
    // down, a request starts it; empty never starts anything.
    property string serverUnit: "koboldcpp"
    // A unit Alvarium started is stopped after this many idle seconds, freeing
    // the GPU; 0 leaves it running. A unit that was already up is left alone.
    property int serverIdleStop: 600
    // True while the unit started for a request is still loading the model.
    property bool startingServer: false
    property bool startedServer: false
    // Who asked: callers check it so they only show their own answers.
    property string requester: ""

    property string state: "idle"
    property string text: ""
    property string reasoning: ""
    property string errorMessage: ""
    // The model that answered the last request, and the last local one (not
    // Muse) that did.
    property string modelName: ""
    property string localModelName: ""
    property string backend: "local"
    readonly property bool busy: state === "thinking" || state === "generating"
    readonly property string scriptPath: decodeURIComponent(Qt.resolvedUrl("scripts/assist-request").toString().replace(/^file:\/\//, ""))
    // A request with backend: "muse" goes to Muse through the Alvarium Muse
    // gadget instead (scripts/assist-muse), with the same events back.
    readonly property string museScriptPath: decodeURIComponent(Qt.resolvedUrl("scripts/assist-muse").toString().replace(/^file:\/\//, ""))

    property var pendingRequest: null
    property bool finished: false

    // Asks the model; a new request replaces one still running. Pass
    // thinking: true to let a reasoning model think before it answers;
    // backend: "muse" to ask Muse, with chat naming its side chat.
    function ask(system, prompt, options) {
        const request = Object.assign({system: system, prompt: prompt, maxTokens: 400, thinking: false, requester: ""}, options || {});
        if (worker.running) {
            pendingRequest = request;
            worker.running = false;
            return;
        }
        start(request);
    }
    function cancel() {
        pendingRequest = null;
        worker.running = false;
        state = "idle";
    }
    function start(request) {
        // State first, so listeners never see the new request's cleared
        // text alongside the last one's finished state.
        requester = request.requester;
        backend = request.backend === "muse" ? "muse" : "local";
        finished = false;
        state = "thinking";
        text = "";
        reasoning = "";
        errorMessage = "";
        idleStop.stop();
        worker.command = request.backend === "muse" ? ["python3", museScriptPath, "--request", JSON.stringify(request)]
            : ["python3", scriptPath, "--endpoint", endpoint, "--model", model, "--unit", serverUnit, "--request", JSON.stringify(request)];
        worker.running = true;
    }
    function fail(message) {
        finished = true;
        errorMessage = message;
        state = "error";
    }
    function handle(line) {
        let event;
        try { event = JSON.parse(line); } catch (error) { return; }
        if (event.event === "starting") startingServer = true;
        else if (event.event === "started") { startingServer = false; startedServer = true; }
        else if (event.event === "model") {
            modelName = event.model.replace(/^koboldcpp\//, "");
            if (backend !== "muse") localModelName = modelName;
        }
        else if (event.event === "thinking") reasoning += event.text;
        else if (event.event === "rewind") {
            // The model closed a think block it never opened: what it wrote
            // so far was a draft, and the real answer follows.
            reasoning += text;
            text = "";
            if (state === "generating") state = "thinking";
        }
        else if (event.event === "text") {
            // Reasoning models lead with blank lines; wait for real words.
            if (state !== "generating" && !event.text.trim().length) return;
            text = state === "generating" ? text + event.text : event.text.replace(/^\s+/, "");
            state = "generating";
        } else if (event.event === "done") {
            finished = true;
            text = text.trim();
            if (text.length) state = "done";
            else fail(event.reason === "length" ? "The model ran out of room before answering." : "The model gave no answer.");
        } else if (event.event === "error") fail(event.message);
    }

    Timer {
        id: idleStop
        interval: Math.max(1, root.serverIdleStop) * 1000
        onTriggered: if (root.startedServer && !root.busy) {
            root.startedServer = false;
            stopper.command = ["systemctl", "--user", "stop", root.serverUnit];
            stopper.running = true;
        }
    }
    Process { id: stopper }
    Process {
        id: worker
        stdout: SplitParser { onRead: line => root.handle(line) }
        onExited: (exitCode) => {
            root.startingServer = false;
            if (root.startedServer && root.serverIdleStop > 0) idleStop.restart();
            if (root.pendingRequest) {
                const request = root.pendingRequest;
                root.pendingRequest = null;
                root.start(request);
            } else if (!root.finished && root.state !== "idle") root.fail("The request stopped unexpectedly.");
        }
    }
}
