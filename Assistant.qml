pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "AssistantPrompts.js" as Prompts

// Everything the assistant keeps: chats, long-term memory, character cards
// and how it talks to the model. The Mod+A panel (modules/bar/AssistantPanel)
// and the Assistant app (modules/assistant/AssistantApp) both show it, live.
//
// Chats are saved to ~/.local/state/alvarium/assistant.json with the memory and
// settings. The open chat's turns are `turns`, a ListModel of {role, content,
// phase, images, notes}: images are newline-separated file paths, `phase` is
// the reply's assist state and `notes` says what it saved to memory.
//
// Each request sends the chat's recent turns with a system prompt built by
// AssistantPrompts.js: the persona or character card, the date and time,
// your current notifications and what it remembers. Nothing leaves the
// machine unless AssistService's endpoint points elsewhere.
Singleton {
    id: root
    property alias turns: model
    readonly property bool busy: mine && AssistService.busy
    readonly property bool mine: AssistService.requester === "assistant"
    readonly property string state: mine ? AssistService.state : "idle"

    // Chats newest first, without their turns: [{id, title, character, updated}].
    property var chats: []
    property string currentChat: ""
    readonly property var current: chats.find(chat => chat.id === currentChat) ?? null
    // Long-term memory: [{text, time}].
    property var memories: []
    // Character cards from characterFolders, as scripts/assistant-characters reads them.
    property var characters: []
    readonly property var character: current && current.character ? characterById(current.character) : null
    // The character new chats start with; "" is the plain assistant.
    property string defaultCharacter: ""

    // How it talks to the model.
    // "local" asks the model server (AssistService), "muse" asks Muse through
    // the Alvarium Muse gadget (scripts/muse-gadget). Muse keeps its own history
    // and takes no system prompt, so characters and memory are local only.
    property string backend: "local"
    readonly property bool usesMuse: backend === "muse"
    // The name you gave your Muse (kept for when it's offline), and whether
    // the gadget is connected to it right now.
    property string museName: ""
    property bool museConnected: false
    // "Hey Muse" starts a call (MuseCall.qml), listening on this computer.
    property bool museWakeWord: false
    // Who answers now: your Muse, the chat's character, or "" for the plain
    // assistant. assistantName never is empty.
    readonly property string speakerName: usesMuse ? (museName || "Muse") : character ? character.name : ""
    readonly property string assistantName: speakerName || "Assistant"
    // Where answers come from, for the line under a chat's title.
    readonly property bool museOffline: usesMuse && !museConnected
    readonly property string sourceLine: usesMuse
        ? (museConnected ? "Through Muse · on Meta's servers" : "Muse isn't connected · check scripts/muse-gadget status")
        : AssistService.startingServer && mine ? "Starting your local model…"
        : (AssistService.localModelName.length ? AssistService.localModelName : "Local model") + " · runs on this computer"
    // Each turn keeps its `speaker`, who wrote it ("" for you and the plain
    // assistant), so a chat that moved between a character and Muse still
    // names each reply rightly.
    function speakerOf(turn) {
        return turn.speaker || (turn.legacy && character ? character.name : "");
    }
    function checkMuse() {
        if (museCheck.running) return;
        museCheck.running = true;
    }
    property real temperature: 0.7
    property int maxTokens: 700
    property bool thinking: false
    property bool memoryEnabled: true
    // Earlier turns sent with each request; older ones are left out so the
    // chat fits the model's context.
    property int historyTurns: 16
    property var characterFolders: [Quickshell.env("HOME") + "/.local/share/alvarium/characters"]
    // Where the Model page finds GGUF files to choose from.
    property string modelFolder: ""
    // Your name in prompts and card macros; empty uses the lock screen's.
    property string userName: ""
    // What {{user}} becomes: the name set here, else the first name on your
    // account, the lock screen's, or your login name.
    readonly property string name: userName || accountName.split(" ")[0] || LockScreenStyle.userName.split(" ")[0] || loginName || "the user"
    readonly property string loginName: { const user = Quickshell.env("USER") || ""; return user.charAt(0).toUpperCase() + user.slice(1); }
    property string accountName: ""
    Process {
        running: true
        command: ["getent", "passwd", Quickshell.env("USER") || ""]
        stdout: StdioCollector { onStreamFinished: root.accountName = ((text.split(":")[4] || "").split(",")[0] || "").trim() }
    }

    property var allTurns: ({})
    property bool loaded: false
    // ALVARIUM_ASSISTANT_STATE moves it: scripts/tests/run-runtime always sets
    // it, so no test can reach your real chats, however early it loads.
    readonly property string statePath: Quickshell.env("ALVARIUM_ASSISTANT_STATE")
        || (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/alvarium/assistant.json"
    readonly property string charactersScript: decodeURIComponent(Qt.resolvedUrl("scripts/assistant-characters").toString().replace(/^file:\/\//, ""))

    ListModel { id: model }

    function characterById(id) { return characters.find(card => card.id === id) ?? null; }
    function uid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36); }

    // ── Chats ──
    // ── The Muse app chat ──
    // Your main Muse chat, as the Muse app shows it (MuseChat.qml), listed
    // while Muse answers. Its turns are Muse's, read again after each change.
    readonly property string museAppChat: "muse-app"
    readonly property bool inMuseApp: currentChat === museAppChat
    // Also what keeps MuseChat (and so its watcher) loaded.
    readonly property bool museAppLive: MuseChat.watching
    function ensureMuseApp() {
        if (!loaded) return;
        // backend, not usesMuse: in onBackendChanged that's still the old value.
        const muse = backend === "muse";
        if (muse && !chats.some(chat => chat.id === museAppChat))
            chats = chats.concat([{id: museAppChat, title: "", via: "muse-app", updated: 0}]).sort((a, b) => b.updated - a.updated);
        else if (!muse && chats.some(chat => chat.id === museAppChat)) deleteChat(museAppChat);
    }
    // MuseChat's newest messages, oldest first: {seq, role, text, at, kind, voice, attachments}.
    function adoptMuseHistory(messages) {
        if (!chats.some(chat => chat.id === museAppChat)) return;
        // Not while you wait for an answer there: read again once it's in.
        if (inMuseApp && busy) return;
        const turns = messages.map(message => ({
            role: message.role,
            content: message.text + (message.attachments ? (message.text ? "\n" : "") + "[" + (message.attachments === 1 ? "an attachment" : message.attachments + " attachments") + " in the Muse app]" : ""),
            phase: "done", images: "",
            notes: message.voice ? (message.role === "user" ? "Said aloud" : "Spoken") : MuseChat.replyKinds.includes(message.kind) ? "" : "Sent by " + (museName || "Muse") + " on its own",
            speaker: message.role === "assistant" ? (museName || "Muse") : ""}));
        const next = Object.assign({}, allTurns);
        next[museAppChat] = turns;
        allTurns = next;
        const newest = messages.length ? messages[messages.length - 1].at || 0 : 0;
        chats = chats.map(chat => chat.id === museAppChat ? Object.assign({}, chat, {updated: Math.max(chat.updated || 0, newest)}) : chat)
            .sort((a, b) => b.updated - a.updated);
        if (inMuseApp) showTurns(museAppChat);
        save();
    }

    function storeTurns() {
        if (!currentChat) return;
        const list = [];
        for (let index = 0; index < model.count; ++index) {
            const turn = model.get(index);
            if (turn.phase === "thinking" || turn.phase === "generating") continue;
            list.push({role: turn.role, content: turn.content, phase: turn.phase, images: turn.images, notes: turn.notes,
                speaker: turn.legacy ? undefined : turn.speaker});
        }
        const next = Object.assign({}, allTurns);
        next[currentChat] = list;
        allTurns = next;
    }
    function showTurns(id) {
        model.clear();
        // A reply saved before turns kept their speaker is `legacy`: it's
        // the chat's character's, named once the cards have loaded.
        for (const turn of allTurns[id] || [])
            model.append({role: turn.role, content: turn.content, phase: turn.phase || "done", images: turn.images || "", notes: turn.notes || "",
                speaker: typeof turn.speaker === "string" ? turn.speaker : "", legacy: typeof turn.speaker !== "string" && turn.role === "assistant"});
    }
    function touch(id, changes) {
        chats = chats.map(chat => chat.id === id ? Object.assign({}, chat, changes, {updated: Date.now()}) : chat)
            .sort((a, b) => b.updated - a.updated);
        save();
    }
    function greet(card) {
        const hello = Prompts.greeting(card, name);
        if (hello.length) model.append({role: "assistant", content: hello, phase: "done", images: "", notes: "", speaker: card.name, legacy: false});
    }
    function newChat(characterId) {
        stop();
        storeTurns();
        const id = uid();
        // Muse is who you talk to while it answers, so a new chat starts
        // without a character.
        const card = usesMuse ? null : characterId === undefined ? characterById(defaultCharacter) : characterById(characterId);
        chats = [{id: id, title: "", character: card ? card.id : "", updated: Date.now()}].concat(chats);
        currentChat = id;
        model.clear();
        greet(card);
        storeTurns();
        save();
        return id;
    }
    function openChat(id) {
        if (id === currentChat || !chats.some(chat => chat.id === id)) return;
        stop();
        storeTurns();
        currentChat = id;
        showTurns(id);
        save();
        if (id === museAppChat) MuseChat.refresh();
    }
    function deleteChat(id) {
        if (id === currentChat) stop();
        const next = Object.assign({}, allTurns);
        delete next[id];
        allTurns = next;
        chats = chats.filter(chat => chat.id !== id);
        if (id === currentChat) {
            currentChat = chats.length ? chats[0].id : "";
            showTurns(currentChat);
        }
        save();
    }
    function renameChat(id, title) { touch(id, {title: String(title).trim()}); }
    function hasYourTurns() {
        for (let index = 0; index < model.count; ++index) if (model.get(index).role === "user") return true;
        return false;
    }
    // Changes who you're talking to: in place while the chat has nothing of
    // yours yet, otherwise in a new chat.
    function setCharacter(id) {
        if (!current || hasYourTurns()) { newChat(id); return; }
        const card = characterById(id);
        touch(currentChat, {character: card ? card.id : ""});
        model.clear();
        greet(card);
        storeTurns();
        save();
    }
    function chatTitle(chat) {
        if (chat.id === museAppChat) return "Muse app";
        if (chat.title) return chat.title;
        if (chat.summary) return chat.summary;
        let first = "";
        if (chat.id === currentChat) {
            for (let index = 0; index < model.count && !first; ++index) if (model.get(index).role === "user") first = model.get(index).content;
        } else first = ((allTurns[chat.id] || []).find(turn => turn.role === "user") || {}).content || "";
        return first ? (first.length > 48 ? first.slice(0, 47).trim() + "…" : first) : "New chat";
    }

    // ── Talking ──
    function notificationLines() {
        return NotificationCenter.notifications.slice().sort((a, b) => b.id - a.id).slice(0, 12).map(notification => {
            const body = String(notification.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim().slice(0, 200);
            return (notification.appName || "An app") + (notification.summary ? ": " + notification.summary : "") + (body ? " — " + body : "");
        });
    }
    function systemPrompt() {
        return Prompts.systemPrompt({
            now: new Date().toLocaleString(Qt.locale(), "dddd d MMMM yyyy, h:mm ap"),
            userName: name,
            notifications: notificationLines(),
            memories: memoryEnabled ? memories.map(memory => memory.text) : null,
            character: character,
        });
    }
    // The magic pointer answers as the plain assistant, with your memory.
    function pointerPrompt() {
        return Prompts.pointerPrompt({
            now: new Date().toLocaleString(Qt.locale(), "dddd d MMMM yyyy, h:mm ap"),
            userName: name,
            notifications: [],
            memories: memoryEnabled ? memories.map(memory => memory.text) : null,
        });
    }
    // Keeps a magic pointer exchange as a chat: [{role, content, images}].
    function adopt(exchange) {
        newChat("");
        if (model.count && model.get(0).role === "assistant") model.clear();
        for (const turn of exchange)
            model.append({role: turn.role, content: turn.content, phase: "done", images: (turn.images || []).join("\n"), notes: "", speaker: turn.speaker || "", legacy: false});
        storeTurns();
        if (usesMuse) touch(currentChat, {via: "muse"});
        save();
        nameChat(currentChat);
    }
    // A reply's <remember> and <forget> tags, applied; returns the notes.
    function applyMemory(reply) {
        const notes = [];
        if (!memoryEnabled) return notes;
        for (const fact of reply.forget) if (forget(fact)) notes.push("Forgot: " + fact);
        for (const fact of reply.remember) if (remember(fact)) notes.push("Remembered: " + fact);
        return notes;
    }
    // Sends a message, optionally with image files for a model that can see.
    // Only the newest turn's images go to the model; earlier ones would fill
    // its context, so they are mentioned instead.
    function send(text, images) {
        const message = String(text).trim();
        const attached = (images || []).filter(path => path.length);
        if (!message.length && !attached.length) return;
        if (busy) stop();
        if (!current) newChat();
        model.append({role: "user", content: message, phase: "done", images: attached.join("\n"), notes: "", speaker: "", legacy: false});
        const history = [];
        const newest = model.count - 1;
        for (let index = Math.max(0, model.count - historyTurns); index < model.count; ++index) {
            const turn = model.get(index);
            const paths = turn.images ? turn.images.split("\n") : [];
            if ((!turn.content.length && !paths.length) || turn.phase === "error") continue;
            if (index === newest) history.push({role: turn.role, content: turn.content, images: paths});
            else history.push({role: turn.role, content: turn.content + (paths.length ? (turn.content.length ? "\n" : "") + "[shared " + (paths.length === 1 ? "an image" : paths.length + " images") + "]" : "")});
        }
        history.push({role: "system", content: Prompts.replyNote(character, name, memoryEnabled)});
        model.append({role: "assistant", content: "", phase: "thinking", images: "", notes: "", speaker: speakerName, legacy: false});
        // A chat Muse answered in is listed under your Muse's name.
        touch(currentChat, usesMuse ? {via: "muse"} : {});
        AssistService.ask(systemPrompt(), "", {messages: history, maxTokens: maxTokens, thinking: thinking, temperature: temperature, requester: "assistant",
            backend: backend, chat: currentChat});
    }
    function stop() {
        if (!busy) return;
        AssistService.cancel();
        const last = model.count - 1;
        if (last >= 0 && model.get(last).role === "assistant") {
            if (model.get(last).content.length) { model.setProperty(last, "phase", "done"); finish(last); }
            else model.remove(last);
        }
    }
    // Asks again for the last reply.
    function regenerate() {
        if (busy) stop();
        let last = model.count - 1;
        while (last >= 0 && model.get(last).role === "assistant") { model.remove(last); --last; }
        if (last < 0) return;
        const turn = model.get(last);
        const text = turn.content, images = turn.images ? turn.images.split("\n") : [];
        model.remove(last);
        send(text, images);
    }
    function clear() { newChat(); }

    // The newest reply follows the request as it streams, memory tags hidden.
    function follow() {
        const last = model.count - 1;
        if (!mine || last < 0 || model.get(last).role !== "assistant" || model.get(last).phase === "done") return;
        const state = AssistService.state;
        if (state === "idle") return;
        if (state === "done") {
            model.setProperty(last, "content", AssistService.text);
            model.setProperty(last, "phase", "done");
            finish(last);
            return;
        }
        model.setProperty(last, "content", state === "error" ? AssistService.errorMessage : Prompts.visibleText(AssistService.text));
        model.setProperty(last, "phase", state);
        if (state === "error") { storeTurns(); save(); }
    }
    // A finished reply: apply what it asked to remember or forget, then save.
    function finish(index) {
        const reply = Prompts.parseReply(model.get(index).content);
        model.setProperty(index, "content", reply.text);
        const notes = [];
        if (memoryEnabled) {
            for (const fact of reply.forget) if (forget(fact)) notes.push("Forgot: " + fact);
            for (const fact of reply.remember) if (remember(fact)) notes.push("Remembered: " + fact);
        }
        model.setProperty(index, "notes", notes.join("\n"));
        storeTurns();
        save();
        if (inMuseApp) { MuseChat.refresh(); return; }
        nameChat(currentChat);
    }

    // Settings from scripts: quickshell ipc -p shell.qml call assistant-store …
    IpcHandler {
        target: "assistant-store"
        function addCharacterFolder(path: string): void {
            const folder = path.trim().replace(/\/+$/, "");
            if (folder.length && !root.characterFolders.includes(folder)) root.characterFolders = root.characterFolders.concat([folder]);
        }
        function setModelFolder(path: string): void { root.modelFolder = path.trim().replace(/\/+$/, ""); }
        function characterNames(): string { return root.characters.map(card => card.name).join("\n"); }
    }

    // ── Titles ──
    // Once a chat's first exchange is done, the model names it in a few words
    // from that pair. A title you give it by renaming always wins.
    function nameChat(id) {
        const chat = chats.find(entry => entry.id === id);
        // A Muse chat keeps its first message as its title, rather than
        // waking the local model just to name it.
        if (!chat || chat.title || chat.summary || titler.running || usesMuse) return;
        const turns = id === currentChat ? Array.from({length: model.count}, (unused, index) => model.get(index)) : (allTurns[id] || []);
        // Skip openers like "hi": name it from the first message with some
        // substance, or from the first one once there have been three.
        const asked = turns.filter(turn => turn.role === "user");
        const question = asked.find(turn => (turn.content.match(/\S+/g) || []).length >= 3 || turn.images.length) || (asked.length >= 3 ? asked[0] : null);
        if (!question) return;
        const answer = turns.slice(turns.indexOf(question) + 1).find(turn => turn.role === "assistant" && turn.phase === "done" && turn.content.length);
        if (!answer) return;
        const clip = text => text.length > 1200 ? text.slice(0, 1200) + "…" : text;
        const exchange = "Them: " + clip(question.content || "[shared an image]") + "\n\nReply: " + clip(answer.content);
        titler.chat = id;
        titler.title = "";
        titler.command = ["python3", AssistService.scriptPath, "--endpoint", AssistService.endpoint, "--model", AssistService.model, "--request", JSON.stringify({
            system: Prompts.TITLE_PROMPT, prompt: exchange, maxTokens: 40, thinking: false, temperature: 0.3, requester: "assistant-title"})];
        titler.running = true;
    }
    Process {
        id: titler
        property string chat: ""
        property string title: ""
        stdout: SplitParser {
            onRead: line => {
                try { const event = JSON.parse(line); if (event.event === "text") titler.title += event.text; } catch (error) {}
            }
        }
        onExited: exitCode => {
            const summary = Prompts.cleanTitle(titler.title);
            if (exitCode === 0 && summary.length && root.chats.some(entry => entry.id === titler.chat && !entry.title))
                root.chats = root.chats.map(entry => entry.id === titler.chat ? Object.assign({}, entry, {summary: summary}) : entry);
            root.save();
        }
    }
    Connections {
        target: AssistService
        function onTextChanged() { root.follow(); }
        function onStateChanged() { root.follow(); }
        function onErrorMessageChanged() { root.follow(); }
    }

    // ── Memory ──
    function remember(text) {
        const fact = String(text).replace(/\s+/g, " ").trim();
        if (!fact.length || memories.some(memory => memory.text.toLowerCase() === fact.toLowerCase())) return false;
        memories = memories.concat([{text: fact, time: Date.now()}]);
        save();
        return true;
    }
    // Forgets the fact that matches best: the same words, or one containing them.
    function forget(text) {
        const wanted = String(text).toLowerCase().trim();
        if (!wanted.length) return false;
        let match = memories.findIndex(memory => memory.text.toLowerCase() === wanted);
        if (match < 0) match = memories.findIndex(memory => memory.text.toLowerCase().includes(wanted) || wanted.includes(memory.text.toLowerCase()));
        if (match < 0) return false;
        removeMemory(match);
        return true;
    }
    function removeMemory(index) { memories = memories.filter((memory, position) => position !== index); save(); }
    function editMemory(index, text) {
        const fact = String(text).replace(/\s+/g, " ").trim();
        if (!fact.length) { removeMemory(index); return; }
        memories = memories.map((memory, position) => position === index ? {text: fact, time: memory.time} : memory);
        save();
    }

    // ── Characters ──
    function reloadCharacters() {
        lister.running = false;
        lister.command = [charactersScript, "list"].concat(characterFolders);
        lister.running = true;
    }
    // Writes a card's fields to its file, or a new card into the first
    // character folder when it has no id, then reloads the list. done(path)
    // gets the card's file, or "" if it couldn't be written.
    function saveCharacter(card, done) {
        writer.callback = done || null;
        writer.command = card.id ? [charactersScript, "save", card.id, JSON.stringify(card)]
            : [charactersScript, "create", characterFolders[0], JSON.stringify(card)];
        writer.running = true;
    }
    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: { try { root.characters = JSON.parse(text); } catch (error) {} }
        }
    }
    Process {
        id: writer
        property var callback: null
        stdout: StdioCollector { id: written }
        onExited: exitCode => {
            const path = exitCode === 0 ? written.text.trim() : "";
            root.reloadCharacters();
            const done = callback;
            callback = null;
            if (done) done(path);
        }
    }
    onCharacterFoldersChanged: if (loaded) { reloadCharacters(); save(); }

    // ── Saving ──
    function save() { if (loaded) saveDelay.restart(); }
    Timer {
        id: saveDelay
        interval: 400
        onTriggered: store.setText(JSON.stringify({
            version: 1,
            currentChat: root.currentChat,
            chats: root.chats.map(chat => Object.assign({}, chat, {turns: root.allTurns[chat.id] || []})),
            memories: root.memories,
            settings: {temperature: root.temperature, maxTokens: root.maxTokens, thinking: root.thinking, memoryEnabled: root.memoryEnabled,
                historyTurns: root.historyTurns, characterFolders: root.characterFolders, userName: root.userName, defaultCharacter: root.defaultCharacter,
                modelFolder: root.modelFolder, backend: root.backend, museName: root.museName, museWakeWord: root.museWakeWord},
        }, null, 1) + "\n")
    }
    onTemperatureChanged: save()
    onBackendChanged: { save(); if (backend === "muse") checkMuse(); ensureMuseApp(); }
    onMuseNameChanged: save()
    onMuseWakeWordChanged: save()
    // While Muse answers, check now and then that the gadget is still
    // connected, and pick up a new name if you renamed your Muse.
    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.usesMuse
        onTriggered: root.checkMuse()
    }
    Process {
        id: museCheck
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("scripts/assist-muse").toString().replace(/^file:\/\//, "")), "--status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const status = JSON.parse(text);
                    root.museConnected = !!status.connected;
                    if (status.name) root.museName = status.name;
                    // Its face and call videos, when they're new.
                    if (root.museConnected) MuseAvatar.refresh(false);
                } catch (error) {
                    root.museConnected = false;
                }
            }
        }
    }
    onMaxTokensChanged: save()
    onThinkingChanged: save()
    onMemoryEnabledChanged: save()
    onUserNameChanged: save()
    onDefaultCharacterChanged: save()
    onModelFolderChanged: save()
    // Tests point this somewhere else before it loads.
    property string pathOverride: ""
    FileView {
        id: store
        path: root.pathOverride || root.statePath
        printErrors: false
        atomicWrites: true
        onLoaded: root.apply(text())
        onLoadFailed: root.apply("")
    }
    function apply(text) {
        if (loaded) return;
        let data = {};
        try { data = text ? JSON.parse(text) : {}; } catch (error) { console.warn("Assistant: assistant.json could not be read; starting fresh"); }
        const settings = data.settings || {};
        for (const key of ["temperature", "maxTokens", "thinking", "memoryEnabled", "historyTurns", "characterFolders", "userName", "defaultCharacter", "modelFolder", "backend", "museName", "museWakeWord"])
            if (settings[key] !== undefined) root[key] = settings[key];
        const turns = {};
        chats = (data.chats || []).map(chat => { turns[chat.id] = chat.turns || []; return {id: chat.id, title: chat.title || "", summary: chat.summary || "", character: chat.character || "", via: chat.via || "", updated: chat.updated || 0}; })
            .sort((a, b) => b.updated - a.updated);
        allTurns = turns;
        memories = (data.memories || []).filter(memory => memory && memory.text);
        currentChat = chats.some(chat => chat.id === data.currentChat) ? data.currentChat : (chats[0]?.id ?? "");
        showTurns(currentChat);
        loaded = true;
        ensureMuseApp();
        reloadCharacters();
    }
}
