import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import "../.."
import "../files" as Files

// Kids Space: a full-screen launcher for a young child. Five pages (Home,
// Play, Read, Watch and Create) hold only what a grown-up has allowed. Touch,
// mouse, keyboard and game controllers all go through input(), so every way
// in moves the same focus. A grown-up changes or leaves it past a sum on the
// parent gate; the choices live in kids-space.json beside this checkout.
Scope {
    id: root
    property alias window: window
    property int page: 0
    // Where arrows and the controller are working: "content", "nav" or "parent".
    property string zone: "content"
    // Focus rings show once keys or a controller are used, and hide on touch.
    property bool keyboardMode: false
    // The layer above the pages: "", "gate", "parent", "apps", "paint", "video" or "book".
    property string overlay: ""
    property var videoItem: null
    property var bookItem: null
    property bool configLoaded: false
    property bool firstRun: false
    property bool minimumLoadElapsed: false
    property bool videosScanned: false
    property bool booksScanned: false
    readonly property bool loading: !(configLoaded && minimumLoadElapsed && (videosScanned && booksScanned || loadTimeout.expired))
    property var config: defaults()
    property var videos: []
    property var books: []

    readonly property string homeDir: Quickshell.env("HOME")
    // For tests and trying it out: a window instead of full screen, a
    // different settings file, and no sounds.
    readonly property bool windowed: Quickshell.env("ALVARIUM_KIDS_WINDOWED") === "1"
    readonly property string configPath: Quickshell.env("ALVARIUM_KIDS_CONFIG") || localPath("../../kids-space.json")
    readonly property bool quiet: Quickshell.env("ALVARIUM_KIDS_QUIET") === "1"
    function localPath(relative) { return decodeURIComponent(Qt.resolvedUrl(relative).toString().replace(/^file:\/\//, "")); }
    function expand(path) { return path.startsWith("~") ? homeDir + path.slice(1) : path; }
    function defaults() { return {name: "", apps: [], videoFolder: "~/Videos/Kids", bookFolder: "~/Documents/Kids Books", recent: [], speech: true, bookPages: {}}; }

    // Apps a grown-up can allow, and the ones they have.
    readonly property var apps: Array.from(DesktopEntries.applications.values)
        .filter(entry => !entry.noDisplay && entry.name.trim().length > 0 && entry.execString.trim().length > 0 && !entry.runInTerminal
            && entry.id !== "org.alvarium.KidsSpace")
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var allowedApps: apps.filter(entry => config.apps.includes(entry.id))

    function categories(entry) { return Array.from(entry.categories ?? []); }
    function pageFor(entry) {
        const list = categories(entry);
        const has = names => names.some(name => list.includes(name));
        if (has(["Graphics", "2DGraphics", "RasterGraphics", "VectorGraphics", "Art", "Sequencer", "Midi"])) return "create";
        if (has(["Video", "Player", "TV"]) || (list.includes("AudioVideo") && !list.includes("Game"))) return "watch";
        if (has(["Literature", "Viewer", "Dictionary"])) return "read";
        return "play";
    }
    function groupFor(entry) {
        const list = categories(entry);
        const has = names => names.some(name => list.includes(name));
        if (has(["LogicGame", "BoardGame", "CardGame"])) return "Puzzles";
        if (has(["Education", "KidsGame", "Math", "Languages", "Science"])) return "Learning";
        if (has(["ArcadeGame", "ActionGame", "SportsGame", "AdventureGame", "Simulation"])) return "Action";
        return "";
    }
    function iconFor(entry) {
        const overrides = WindowIconOverrides.forApp(entry.id, entry.id, entry.categories);
        const themed = overrides.icon || entry.icon || "application-x-executable";
        const name = WindowIconOverrides.customIcon(entry.id, entry.id, themed) || themed;
        return WindowIconOverrides.iconSource(name) || (Quickshell.hasThemeIcon(name) ? Quickshell.iconPath(name) : "");
    }
    function appItem(entry) {
        return {key: "app:" + entry.id, kind: "app", name: entry.name, image: iconFor(entry), symbol: "apps", group: groupFor(entry), entry: entry};
    }
    readonly property var paintItem: ({key: "paint", kind: "paint", name: "Paint", image: "", symbol: "brush", group: "", color: "#FF9F7A"})
    // The most recently opened first, otherwise in the order given.
    function byRecent(list) {
        const recent = config.recent ?? [];
        const rank = item => { const at = recent.indexOf(item.key); return at < 0 ? recent.length : at; };
        return list.map((item, index) => ({item, index}))
            .sort((a, b) => rank(a.item) - rank(b.item) || a.index - b.index)
            .map(pair => pair.item);
    }
    // Every allowed app, for My apps on Home and the All apps sheet.
    readonly property var appItems: byRecent(allowedApps.map(appItem))
    // Everything on each page.
    readonly property var itemsByPage: {
        const result = {play: [], read: books.slice(), watch: videos.slice(), create: [paintItem]};
        for (const entry of allowedApps) result[pageFor(entry)].push(appItem(entry));
        for (const key of Object.keys(result)) result[key] = byRecent(result[key]);
        return result;
    }
    readonly property var everything: itemsByPage.play.concat(itemsByPage.read, itemsByPage.watch, itemsByPage.create)
    function imageFor(item) {
        if (!item) return "";
        if (item.kind === "video" || item.kind === "book") {
            thumbnails.request(item.url, item.key);
            return thumbnails.results[item.key] ?? "";
        }
        return item.image ?? "";
    }

    // Opening things.
    function sound(name) { if (!quiet) Quickshell.execDetached(["pw-play", localPath("../../assets/sounds/" + name + ".oga")]); }
    // Reads a name or a joke aloud, cutting off whatever was being said.
    readonly property bool speaking: !quiet && config.speech !== false
    property string speechEngine: ""
    property string lastSaid: ""
    function say(text) {
        if (!text) return;
        lastSaid = text;
        if (speaking && speech.running) speech.write(text.replace(/\s+/g, " ") + "\n");
    }
    function remember(key) {
        const next = Object.assign({}, config);
        next.recent = [key].concat((config.recent ?? []).filter(other => other !== key)).slice(0, 24);
        config = next;
        save();
    }
    function run(command) { Quickshell.execDetached([localPath("../../scripts/kids-space-run"), "--"].concat(command)); }
    function open(item) {
        if (!item) return;
        sound("button-pressed");
        say(item.name);
        remember(item.key);
        if (item.kind === "paint") overlay = "paint";
        else if (item.kind === "video") { videoItem = item; overlay = "video"; }
        else if (item.kind === "book") { bookItem = item; overlay = "book"; }
        else {
            const command = Array.from(item.entry.command ?? []);
            if (command.length) run(command); else item.entry.execute();
        }
    }
    function goTo(index) {
        index = Math.max(0, Math.min(KidsStyle.pages.length - 1, index));
        if (index === page) return;
        page = index;
        sound("switch-on");
        say(KidsStyle.pages[index].label);
    }
    function closeOverlay() {
        const was = overlay;
        overlay = "";
        stage.forceActiveFocus();
        if (was === "parent") rescan();
    }

    // Every way of moving lands here: keys, the controller, and the nav bar.
    function input(action) {
        keyboardMode = true;
        if (loading) return;
        const layer = overlay === "gate" ? gate : overlay === "paint" ? paint : overlay === "video" ? player : overlay === "book" ? reader : overlay === "parent" ? parentPanel : overlay === "apps" ? allApps : null;
        if (layer) { layer.input(action); return; }
        if (action === "home") { goTo(0); zone = "content"; return; }
        if (action === "prev") { goTo(page - 1); return; }
        if (action === "next") { goTo(page + 1); return; }
        if (zone === "parent") {
            if (action === "left" || action === "back") zone = "nav";
            else if (action === "activate") overlay = "gate";
            return;
        }
        if (zone === "nav") {
            if (action === "left") goTo(page - 1);
            else if (action === "right") { if (page === KidsStyle.pages.length - 1) zone = "parent"; else goTo(page + 1); }
            else if (action === "up" || action === "activate") zone = "content";
            else if (action === "back") goTo(0);
            return;
        }
        if (pages[page].input(action)) return;
        if (action === "down") zone = "nav";
        else if (action === "back") { if (page === 0) zone = "nav"; else goTo(0); }
    }
    readonly property var keyActions: ({
        [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up", [Qt.Key_Down]: "down",
        [Qt.Key_Return]: "activate", [Qt.Key_Enter]: "activate", [Qt.Key_Space]: "activate",
        [Qt.Key_Escape]: "back", [Qt.Key_Backspace]: "back", [Qt.Key_Tab]: "next", [Qt.Key_Backtab]: "prev", [Qt.Key_Home]: "home"
    })
    function key(event) {
        if (overlay === "gate" && event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            keyboardMode = true;
            gate.digit(event.key - Qt.Key_0);
            event.accepted = true;
            return;
        }
        const action = keyActions[event.key];
        if (!action) return;
        event.accepted = true;
        input(action);
    }
    readonly property var pages: [home, playPage, readPage, watchPage, createPage]

    // Settings.
    function applyConfig(text) {
        try {
            const read = JSON.parse(text);
            config = Object.assign(defaults(), read);
        } catch (error) {
            console.warn("Kids Space: kids-space.json could not be read; using defaults");
        }
        configLoaded = true;
        rescan();
    }
    function save() { store.setText(JSON.stringify(config, null, 2) + "\n"); }
    function update(changes) {
        config = Object.assign({}, config, changes);
        save();
    }
    FileView {
        id: store
        path: root.configPath
        printErrors: false
        onLoaded: root.applyConfig(text())
        onLoadFailed: {
            root.firstRun = true;
            root.configLoaded = true;
            root.rescan();
        }
    }

    // Videos and books come from folders a grown-up fills; the first folder
    // level becomes the chips on those pages.
    function prettyName(file) {
        const base = file.split("/").pop().replace(/\.[^.]+$/, "").replace(/[._-]+/g, " ").replace(/\s+/g, " ").trim();
        return base.length ? base.charAt(0).toLocaleUpperCase() + base.slice(1) : file;
    }
    function mediaItems(kind, folder, files) {
        return files.sort((a, b) => a.localeCompare(b)).map(relative => {
            const path = folder + "/" + relative;
            const parts = relative.split("/");
            return {key: kind + ":" + path, kind: kind, name: prettyName(relative), path: path, url: "file://" + path.split("/").map(encodeURIComponent).join("/"),
                group: parts.length > 1 ? prettyName(parts[0]) : "", symbol: kind === "video" ? "play_circle" : "menu_book", image: ""};
        });
    }
    function rescan() {
        videoScan.found = [];
        videoScan.command = ["find", "-L", expand(config.videoFolder), "-maxdepth", "3", "-type", "f", "-iregex",
            ".*\\.\\(mp4\\|mkv\\|webm\\|mov\\|m4v\\|avi\\|ogv\\)", "-printf", "%P\\n"];
        videoScan.running = true;
        bookScan.found = [];
        bookScan.command = ["find", "-L", expand(config.bookFolder), "-maxdepth", "3", "-type", "f", "-iregex",
            ".*\\.\\(pdf\\|epub\\|cbz\\|cbr\\)", "-printf", "%P\\n"];
        bookScan.running = true;
    }
    Process {
        id: videoScan
        property var found: []
        stdout: SplitParser { onRead: line => videoScan.found.push(line) }
        onExited: {
            root.videos = root.mediaItems("video", root.expand(root.config.videoFolder), found);
            root.videosScanned = true;
        }
    }
    Process {
        id: bookScan
        property var found: []
        stdout: SplitParser { onRead: line => bookScan.found.push(line) }
        onExited: {
            root.books = root.mediaItems("book", root.expand(root.config.bookFolder), found);
            root.booksScanned = true;
        }
    }
    Files.Thumbnails { id: thumbnails }

    Timer { running: true; interval: 1400; onTriggered: root.minimumLoadElapsed = true }
    Timer { id: loadTimeout; property bool expired: false; running: true; interval: 5000; onTriggered: expired = true }
    onLoadingChanged: {
        if (loading) return;
        if (firstRun) overlay = "parent";
        else say(config.name ? "Hi " + config.name + "!" : "Hi there!");
    }

    // Game controllers, through scripts/kids-gamepad. Only the focused
    // window listens, so a game the child opened keeps its own controls.
    Process {
        id: gamepad
        running: true
        command: ["python3", root.localPath("../../scripts/kids-gamepad")]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const action = JSON.parse(line).action;
                    if (window.active && action) root.input(action);
                } catch (error) {}
            }
        }
        onExited: gamepadRestart.restart()
    }
    Timer { id: gamepadRestart; interval: 5000; onTriggered: gamepad.running = true }

    // Speech, through scripts/kids-say. Its first line names the engine
    // ("" when none is installed), for the grown-ups' settings.
    Process {
        id: speech
        running: true
        stdinEnabled: true
        command: ["python3", root.localPath("../../scripts/kids-say")]
        stdout: SplitParser {
            onRead: line => {
                try { root.speechEngine = JSON.parse(line).engine ?? ""; } catch (error) {}
            }
        }
        onExited: speechRestart.restart()
    }
    Timer { id: speechRestart; interval: 5000; onTriggered: speech.running = true }

    IpcHandler {
        target: "kids-space"
        function open(): void {
            window.visible = true;
            window.requestActivate();
        }
    }

    Controls.ApplicationWindow {
        id: window
        visible: true
        width: 1280
        height: 800
        title: "Kids Space"
        color: KidsStyle.night
        Component.onCompleted: if (!root.windowed) showFullScreen()
        onActiveChanged: if (active && root.overlay === "") stage.forceActiveFocus()

        Item {
            id: stage
            objectName: "kidsStage"
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => root.key(event)

            KidsBackground { anchors.fill: parent }

            KidsPageSlot {
                index: 0; current: root.page
                KidsHome { id: home; objectName: "kidsHome"; anchors.fill: parent; space: root; active: root.page === 0 }
            }
            KidsPageSlot {
                index: 1; current: root.page
                KidsCategoryPage { id: playPage; objectName: "kidsPlay"; anchors.fill: parent; space: root; pageIndex: 1 }
            }
            KidsPageSlot {
                index: 2; current: root.page
                KidsCategoryPage { id: readPage; anchors.fill: parent; space: root; pageIndex: 2 }
            }
            KidsPageSlot {
                index: 3; current: root.page
                KidsCategoryPage { id: watchPage; objectName: "kidsWatch"; anchors.fill: parent; space: root; pageIndex: 3 }
            }
            KidsPageSlot {
                index: 4; current: root.page
                KidsCategoryPage { id: createPage; objectName: "kidsCreate"; anchors.fill: parent; space: root; pageIndex: 4 }
            }

            KidsNavBar {
                id: navBar
                objectName: "kidsNavBar"
                z: 10
                space: root
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Units.dp(20)
            }
            KidsRoundButton {
                objectName: "kidsParentButton"
                z: 10
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Units.dp(28)
                symbol: "lock"
                accessibleName: "Grown-ups"
                focused: root.keyboardMode && root.zone === "parent" && root.overlay === ""
                onFocusedChanged: if (focused) root.say("Grown-ups")
                onClicked: { root.sound("button-pressed"); root.overlay = "gate"; }
            }

            KidsAllApps { id: allApps; z: 20; objectName: "kidsAllApps"; anchors.fill: parent; space: root; shown: root.overlay === "apps" }
            KidsVideoPlayer { id: player; z: 20; objectName: "kidsVideo"; anchors.fill: parent; space: root; shown: root.overlay === "video" }
            KidsBookReader { id: reader; z: 20; objectName: "kidsBook"; anchors.fill: parent; space: root; shown: root.overlay === "book" }
            KidsPaint { id: paint; z: 20; objectName: "kidsPaint"; anchors.fill: parent; space: root; shown: root.overlay === "paint" }
            KidsParentGate { id: gate; z: 20; objectName: "kidsGate"; anchors.fill: parent; space: root; shown: root.overlay === "gate" }
            KidsParentPanel { id: parentPanel; z: 20; objectName: "kidsParent"; anchors.fill: parent; space: root; shown: root.overlay === "parent" }
            KidsLoading { z: 30; anchors.fill: parent; shown: root.loading }

            // Sits above everything without taking events, so any touch or
            // click puts the focus rings away until a key is pressed again.
            Item {
                anchors.fill: parent
                z: 40
                PointHandler {
                    acceptedButtons: Qt.AllButtons
                    onActiveChanged: if (active) root.keyboardMode = false
                }
            }
        }
    }
}
