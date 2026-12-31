pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist
import "../../AssistantPrompts.js" as Prompts

// The magic pointer. Mod+G turns magic pointer mode on (the cursor sparkles
// and the top bar shows it) and off again. In the mode, wiggle the pointer and
// the screen holds still under an assist glow: click something, or drag around
// it, and ask the assistant about it in a bubble right there. Escape or a
// right-click closes the selection and leaves the mode on.
//
// The screen is captured first and shown frozen, so what you select is what
// the model sees. Captures go in the runtime folder, which empties when you
// log out. Wiggles are only watched for while the mode is on.
Scope {
    id: root
    // idle, capturing, selecting, asking
    property string phase: "idle"
    onPhaseChanged: { MagicPointerState.phase = phase; cursorTheme(armed || phase !== "idle"); }
    // Magic pointer mode: Mod+G turns it on and off.
    readonly property bool armed: MagicPointerState.armed
    onArmedChanged: cursorTheme(armed || phase !== "idle")
    function toggle() {
        if (MagicPointerState.armed) { disarm(); return; }
        MagicPointerState.armed = true;
        if (!MagicPointerState.introSeen) introCard.open();
    }
    function disarm() { cancel(); introCard.close(false); MagicPointerState.armed = false; cursorTheme(false); }
    // What the mode is and how to use it, the first times it's turned on.
    MagicPointerIntro { id: introCard }
    readonly property alias introCard: introCard
    // While it's out, the cursor is the magic pointer's: Hyprland draws the
    // cursor for Alvarium's windows too, so switching its theme is enough. The
    // shell starting puts the usual one back, in case it stopped mid-pointer.
    readonly property string normalCursor: Quickshell.env("XCURSOR_THEME") || "Alvarium-Cursors"
    readonly property string cursorSize: Quickshell.env("XCURSOR_SIZE") || "24"
    property bool magicCursor: false
    function cursorTheme(magic) {
        if (magic === magicCursor) return;
        magicCursor = magic;
        cursorSwitch.command = ["hyprctl", "setcursor", magic ? "Alvarium-Cursors-Magic" : normalCursor, cursorSize];
        cursorSwitch.running = false;
        cursorSwitch.running = true;
    }
    Component.onCompleted: { magicCursor = true; cursorTheme(false); }
    Process { id: cursorSwitch }
    Connections { target: MagicPointerState; function onCancelRequested() { root.disarm(); } }
    property var targetScreen: null
    property string shot: ""
    property string crop: ""
    property point pointer: Qt.point(0, 0)
    property rect selection: Qt.rect(0, 0, 0, 0)
    // The exchange in the bubble: [{role, content, images}].
    property var exchange: []
    // With Muse as the model, each selection is its own Muse side chat.
    property string pointerChat: ""
    property string reply: ""
    property string replyState: "idle"
    property string notes: ""
    property var reserved: [0, 0, 0, 0]
    // The crop is written and can be shown.
    property bool cropReady: false
    readonly property string folder: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/alvarium-pointer"
    readonly property string scripts: decodeURIComponent(Qt.resolvedUrl("../../scripts/").toString().replace(/^file:\/\//, ""))

    // Brings up the selection at a global position (the cursor's when omitted).
    function activate(x, y) {
        if (introCard.shown) return;
        if (phase !== "idle") { if (phase === "selecting") cancel(); return; }
        const monitor = x === undefined ? Hyprland.focusedMonitor
            : Hyprland.monitors.values.find(entry => x >= entry.x && y >= entry.y && x < entry.x + entry.width / entry.scale && y < entry.y + entry.height / entry.scale) ?? Hyprland.focusedMonitor;
        if (!monitor) return;
        targetScreen = Quickshell.screens.find(screen => screen.name === monitor.name) ?? Quickshell.screens[0];
        pointer = x === undefined ? Qt.point(-1, -1) : Qt.point(x - targetScreen.x, y - targetScreen.y);
        capture.monitor = monitor.name;
        phase = "capturing";
        shot = folder + "/screen-" + Date.now() + ".png";
        capture.command = ["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1" && rm -f "$1"/*.png; grim -o "$2" "$3" && hyprctl -j monitors', "sh", folder, monitor.name, shot];
        capture.running = true;
    }
    function cancel() {
        if (AssistService.requester === "pointer" && AssistService.busy) AssistService.cancel();
        phase = "idle";
        exchange = [];
        reply = "";
        notes = "";
        replyState = "idle";
    }
    // Chooses what to ask about (in the overlay's coordinates) and crops it.
    function select(area) {
        pointerChat = String(Date.now());
        selection = area;
        phase = "asking";
        exchange = [];
        reply = "";
        notes = "";
        replyState = "idle";
        cropReady = false;
        crop = folder + "/selection-" + Date.now() + ".png";
        cropper.command = ["python3", "-I", "-c",
            "import sys\nfrom PIL import Image\nimage = Image.open(sys.argv[1])\nscale = image.width / float(sys.argv[2])\n"
            + "x, y, w, h = (round(float(value) * scale) for value in sys.argv[3:7])\nimage.crop((x, y, x + w, y + h)).save(sys.argv[7])",
            shot, String(targetScreen.width), String(area.x + stage.offsetX), String(area.y + stage.offsetY), String(area.width), String(area.height), crop];
        cropper.running = true;
    }
    function pickArea(area) { stage.pick(area); }
    function ask(question) {
        const text = String(question).trim();
        if (!text.length || cropper.running) return;
        // Earlier turns go as text; only this turn carries the image.
        const history = exchange.map(turn => ({role: turn.role, content: turn.content}));
        if (history.length) history[0].content += "\n[the selected part of the screen]";
        history.push({role: "user", content: text, images: history.length ? [] : [crop]});
        if (history.length > 1) history[0].images = [crop];
        history.push({role: "system", content: Prompts.replyNote(null, Assistant.name, Assistant.memoryEnabled)});
        exchange = exchange.concat([{role: "user", content: text, images: exchange.length ? [] : [crop]}]);
        reply = "";
        notes = "";
        replyState = "thinking";
        AssistService.ask(Assistant.pointerPrompt(), "", {messages: history, maxTokens: 500, thinking: false, temperature: 0.6, requester: "pointer",
            backend: Assistant.backend, chat: "pointer-" + pointerChat});
    }
    // Moves the exchange into a chat in the Assistant app.
    function continueInChat() {
        Assistant.adopt(exchange);
        cancel();
        launcher.running = true;
    }

    Connections {
        target: AssistService
        function onTextChanged() { root.follow(); }
        function onStateChanged() { root.follow(); }
    }
    function follow() {
        if (AssistService.requester !== "pointer" || replyState === "idle" || replyState === "done") return;
        const state = AssistService.state;
        if (state === "idle") return;
        replyState = state;
        if (state === "error") { reply = AssistService.errorMessage; return; }
        reply = Prompts.visibleText(AssistService.text);
        if (state === "done") {
            const parsed = Prompts.parseReply(AssistService.text);
            reply = parsed.text;
            notes = Assistant.applyMemory(parsed).join("\n");
            exchange = exchange.concat([{role: "assistant", content: reply, speaker: Assistant.usesMuse ? Assistant.speakerName : ""}]);
        }
    }

    Process {
        id: capture
        property string monitor: ""
        stdout: StdioCollector { id: monitors }
        onExited: exitCode => {
            if (root.phase !== "capturing") return;
            if (exitCode !== 0) { root.phase = "idle"; return; }
            try {
                const entry = JSON.parse(monitors.text).find(item => item.name === capture.monitor);
                root.reserved = entry?.reserved ?? [0, 0, 0, 0];
                // A scaled monitor reports reserved space in logical pixels already.
            } catch (error) { root.reserved = [0, 0, 0, 0]; }
            if (root.pointer.x >= 0) root.pointer = Qt.point(root.pointer.x - root.reserved[0], root.pointer.y - root.reserved[1]);
            root.phase = "selecting";
        }
    }
    Process { id: cropper; onExited: exitCode => root.cropReady = exitCode === 0 }
    Process { id: launcher; command: [root.scripts + "launch-alvarium-app", "assistant"] }

    // In the mode, a wiggle brings up the selection.
    Process {
        running: root.armed
        command: [root.scripts + "magic-pointer-watch"]
        stdout: SplitParser {
            onRead: line => {
                try { const event = JSON.parse(line); if (event.event === "wiggle") root.activate(event.x, event.y); } catch (error) {}
            }
        }
    }
    IpcHandler {
        target: "magic-pointer"
        // Mod+G: magic pointer mode on or off.
        function toggle(): void { root.toggle(); }
        function arm(): void { MagicPointerState.armed = true; }
        // The intro card, even after Don't show again.
        function intro(): void { introCard.open(); }
        function disarm(): void { root.disarm(); }
        // Straight to the selection, as a wiggle does.
        function activate(): void { root.activate(); }
        function cancel(): void { root.cancel(); }
        function ask(question: string): void { root.ask(question); }
        function phase(): string { return root.phase; }
        // Selects an area of the overlay, as a drag would (for scripts and tests).
        function pick(x: real, y: real, width: real, height: real): void { if (root.phase === "selecting") root.pickArea(Qt.rect(x, y, width, height)); }
    }

    PanelWindow {
        id: overlay
        screen: root.targetScreen
        visible: root.phase === "selecting" || root.phase === "asking" || leaving.running
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        // Below the bar, so its indicator stays live; the frozen screen is
        // shifted to line up with the real one.
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "alvarium-magic-pointer"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.phase === "selecting" || root.phase === "asking" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property bool shown: root.phase === "selecting" || root.phase === "asking"
        readonly property var effects: Motion.fallback("default", "effects", Motion.scheme)
        property real presence: shown ? 1 : 0
        Behavior on presence {
            NumberAnimation { id: leaving; duration: overlay.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: overlay.effects.curve }
        }

        Item {
            id: stage
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.cancel()

            // Where this window sits on its screen (it starts below the bar).
            // Hyprland's reserved space [left, top, right, bottom], read at capture.
            readonly property real offsetX: root.reserved[0] || 0
            readonly property real offsetY: root.reserved[1] || 0
            // The screen, held still.
            Image {
                id: frozen
                x: -stage.offsetX
                y: -stage.offsetY
                width: root.targetScreen?.width ?? stage.width
                height: root.targetScreen?.height ?? stage.height
                // Only once grim has written it.
                source: root.shot.length && root.phase !== "capturing" && root.phase !== "idle" ? "file://" + root.shot : ""
                cache: false
                asynchronous: false
                smooth: true
            }
            // Dim everything but the selection.
            readonly property rect hole: root.phase === "asking" || drag.active ? drag.area : Qt.rect(0, 0, 0, 0)
            Repeater {
                model: [
                    Qt.rect(0, 0, stage.width, stage.hole.y),
                    Qt.rect(0, stage.hole.y + stage.hole.height, stage.width, stage.height - stage.hole.y - stage.hole.height),
                    Qt.rect(0, stage.hole.y, stage.hole.x, stage.hole.height),
                    Qt.rect(stage.hole.x + stage.hole.width, stage.hole.y, stage.width - stage.hole.x - stage.hole.width, stage.hole.height)
                ]
                delegate: Rectangle {
                    required property rect modelData
                    x: modelData.x; y: modelData.y; width: Math.max(0, modelData.width); height: Math.max(0, modelData.height)
                    color: Colors.scrim
                    opacity: 0.38 * overlay.presence
                }
            }
            // The screen's edge lights up while it's listening for a pick.
            Assist.AssistGradient {
                anchors.fill: parent
                outline: true
                outlineWidth: Units.dp(3)
                assistState: "listening"
                angle: 90
                position: 1
                tailLength: 1.2
                opacity: (root.phase === "selecting" ? 0.9 : 0) * overlay.presence
                Behavior on opacity { NumberAnimation { duration: overlay.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: overlay.effects.curve } }
            }

            // Click to pick what's around the pointer; drag to draw around it.
            function pick(area) { drag.area = area; root.select(area); }
            MouseArea {
                id: drag
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.ArrowCursor
                property point start: Qt.point(0, 0)
                property bool active: false
                property rect area: Qt.rect(0, 0, 0, 0)
                property point hover: root.pointer
                onPositionChanged: mouse => {
                    hover = Qt.point(mouse.x, mouse.y);
                    if (!pressed || root.phase !== "selecting") return;
                    if (!active && Math.hypot(mouse.x - start.x, mouse.y - start.y) > Units.dp(6)) active = true;
                    if (active) area = Qt.rect(Math.min(start.x, mouse.x), Math.min(start.y, mouse.y), Math.abs(mouse.x - start.x), Math.abs(mouse.y - start.y));
                }
                onPressed: mouse => {
                    if (mouse.button === Qt.RightButton) { root.cancel(); return; }
                    if (root.phase === "asking") { root.cancel(); return; }
                    start = Qt.point(mouse.x, mouse.y);
                    active = false;
                }
                onReleased: mouse => {
                    if (mouse.button !== Qt.LeftButton || root.phase !== "selecting") return;
                    if (!active || area.width < Units.dp(16) || area.height < Units.dp(16)) {
                        // A click: the area around the pointer.
                        const width = Math.min(Units.dp(640), stage.width), height = Math.min(Units.dp(400), stage.height);
                        area = Qt.rect(Math.max(0, Math.min(stage.width - width, mouse.x - width / 2)),
                            Math.max(0, Math.min(stage.height - height, mouse.y - height / 2)), width, height);
                    }
                    active = false;
                    root.select(area);
                }
            }

            // The selection's edge: the assist gradient, busy while it answers.
            Item {
                id: frame
                visible: drag.active || root.phase === "asking"
                x: drag.area.x; y: drag.area.y; width: drag.area.width; height: drag.area.height
                Assist.AssistGradient {
                    id: frameEdge
                    anchors.fill: parent
                    anchors.margins: -Units.dp(2)
                    radius: Units.md.sys.shape.corner.medium
                    outline: true
                    outlineWidth: Units.dp(2)
                    solid: true
                    assistState: root.replyState === "idle" ? "listening" : root.replyState
                    angle: 0
                    position: 1
                    tailLength: 2
                }
            }

            UI.TypeText {
                visible: root.phase === "selecting"
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Units.dp(48)
                text: "Click something, or drag around it, to ask about it · Esc to leave"
                typescale: Typography.label.large
                color: "white"
                style: Text.Outline
                styleColor: Qt.rgba(0, 0, 0, 0.5)
                opacity: overlay.presence
            }

            MagicPointerBubble {
                id: bubble
                pointer: root
                backdrop: frozen
                shown: root.phase === "asking"
                // Beside the selection: right, else left, else below or inside.
                readonly property real gap: Units.dp(16)
                readonly property rect area: drag.area
                x: area.x + area.width + gap + width <= stage.width - gap ? area.x + area.width + gap
                    : area.x - gap - width >= gap ? area.x - gap - width
                    : Math.max(gap, Math.min(stage.width - width - gap, area.x))
                y: (x >= area.x + area.width || x + width <= area.x)
                    ? Math.max(gap, Math.min(stage.height - height - gap, area.y))
                    : Math.min(stage.height - height - gap, area.y + area.height + gap)
            }
        }
    }
}
