pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

// Alvarium Jellyfin: browses a Jellyfin server and plays in its own window (or,
// when the mpv component can't load, through Alvarium Player), reporting
// playback progress back to the server.
Scope {
    id: root
    readonly property string configRoot: decodeURIComponent(Qt.resolvedUrl("../..").toString().replace(/^file:\/\//, "")).replace(/\/$/, "")
    readonly property string playerConfig: configRoot + "/video-player.qml"
    readonly property string requestPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/alvarium-jellyfin-play.json"

    property var views: []
    // Navigation stack of {kind: "home" | "library" | "item", item}.
    property var stack: [{kind: "home", item: null}]
    readonly property var page: stack[stack.length - 1]
    readonly property string pageKey: page.kind + (page.item ? page.item.Id : "") + ":" + stack.length
    readonly property string pageTitle: page.kind === "home" ? "Home" : page.item ? page.item.Name || "" : ""
    // TV layout: chosen outright, or (Automatic) whenever the window is full screen.
    readonly property bool fullScreen: window.visibility === Window.FullScreen
    readonly property bool tvMode: api.layout === "tv" || (api.layout === "auto" && fullScreen)
    // Everything is drawn larger from across the room. Only this app's process.
    Binding { target: Units; property: "scale"; value: root.tvMode ? 1.3 : 1 }
    function setLayout(mode) {
        api.layout = mode;
        if (mode === "tv" && !fullScreen) window.showFullScreen();
        else if (mode === "desktop" && fullScreen) window.showNormal();
    }
    function toggleFullScreen() { if (fullScreen) window.showNormal(); else window.showFullScreen(); }
    function currentPage() { return tvMode ? (tvLoader.item ? tvLoader.item.page : null) : pageLoader.item; }
    readonly property int railIndex: page.kind === "home" && stack.length === 1 ? 0
        : stack.length === 1 && page.item ? 1 + views.findIndex(view => view.Id === page.item.Id) : -1

    JellyfinApi {
        id: api
        onStateChanged: if (state === "ready") root.loadViews()
        onSessionEnded: reason => { signIn.notice = reason; root.stack = [{kind: "home", item: null}]; }
    }
    Component.onCompleted: ShellSettings.initialise()

    function loadViews() {
        api.get("/UserViews", {userId: api.userId}, (error, result) => { views = !error && result ? result.Items : []; });
    }
    function iconFor(view) {
        return ({movies: "movie", tvshows: "tv", music: "library_music", boxsets: "video_library",
                 homevideos: "video_camera_back", musicvideos: "music_video", playlists: "playlist_play"})[view.CollectionType] || "folder";
    }
    function navigate(entry) {
        // Remember where the highlight was, to come back to it.
        const current = currentPage();
        if (current && typeof current.focusState === "function") stack[stack.length - 1].focusState = current.focusState();
        stack = stack.concat([entry]);
    }
    function back() { if (stack.length > 1) stack = stack.slice(0, -1); }
    function openItem(item) {
        if (!item) return;
        const detailTypes = ["Movie", "Series", "Season", "Episode", "BoxSet", "Video", "MusicVideo"];
        if (item.IsFolder && !detailTypes.includes(item.Type)) navigate({kind: "library", item: item});
        else navigate({kind: "item", item: item});
    }
    function showRoot(index) {
        stack = index === 0 ? [{kind: "home", item: null}] : [{kind: "library", item: views[index - 1]}];
    }
    function refreshPage() {
        const current = currentPage();
        if (current && typeof current.refresh === "function") current.refresh();
    }

    // ---- Playback ----
    // {item, url, playSessionId, positionTicks, embedded}
    property var session: null
    // The built-in player, loaded on first use and kept (mpv is slow to start).
    property bool playerWanted: false
    readonly property var player: playerLoader.status === Loader.Ready ? playerLoader.item : null
    readonly property bool playerOpen: !!player && player.open

    function episodeLabel(item) {
        return item.ParentIndexNumber !== undefined && item.IndexNumber !== undefined ? "S" + item.ParentIndexNumber + ":E" + item.IndexNumber : "";
    }
    function play(item, fromStart) {
        if (!item || item.IsFolder) { openItem(item); return; }
        if (session) reportStopped();
        const userData = item.UserData || {};
        const startTicks = fromStart || userData.Played ? 0 : (userData.PlaybackPositionTicks || 0);
        const title = item.Type === "Episode" ? [item.SeriesName, episodeLabel(item), item.Name].filter(Boolean).join(" · ") : item.Name;
        const url = api.streamUrl(item);
        let id = "";
        for (let i = 0; i < 32; ++i) id += Math.floor(Math.random() * 16).toString(16);
        const headers = ['Authorization: MediaBrowser Token="' + api.token + '"'];
        playerWanted = true;
        const embedded = playerLoader.status !== Loader.Error;
        session = {item: item, url: url, playSessionId: id, positionTicks: startTicks, seen: false, misses: 0, embedded: embedded};
        if (embedded) {
            const options = {title: item.Type === "Episode" ? item.SeriesName || item.Name : item.Name,
                subtitle: item.Type === "Episode" ? [episodeLabel(item), item.Name].filter(Boolean).join(" · ") : [item.ProductionYear, item.OfficialRating].filter(Boolean).join(" · "),
                startMs: Math.round(startTicks / 10000), headers: headers};
            if (player) player.start(url, options);
            else playerLoader.pending = {url: url, options: options};
        } else {
            // The request file lives in the private runtime dir; the player deletes it after reading.
            requestFile.setText(JSON.stringify({url: url, title: title, startMs: Math.round(startTicks / 10000), headers: headers}));
            playerOpen.retried = false;
            playerOpen.running = true;
        }
        api.post("/Sessions/Playing", {ItemId: item.Id, MediaSourceId: item.Id, PlaySessionId: id, PositionTicks: startTicks,
            PlayMethod: "DirectPlay", CanSeek: true, IsPaused: false}, () => {});
    }
    function reportProgress(status) {
        if (!session) return;
        session.positionTicks = Math.round(status.position * 10000);
        api.post("/Sessions/Playing/Progress", {ItemId: session.item.Id, MediaSourceId: session.item.Id, PlaySessionId: session.playSessionId,
            PositionTicks: session.positionTicks, IsPaused: !status.playing, PlayMethod: "DirectPlay", CanSeek: true, EventName: "TimeUpdate"}, () => {});
    }
    function reportStopped() {
        const finished = session;
        if (!finished) return;
        session = null;
        api.post("/Sessions/Playing/Stopped", {ItemId: finished.item.Id, MediaSourceId: finished.item.Id,
            PlaySessionId: finished.playSessionId, PositionTicks: finished.positionTicks}, () => refreshDelay.restart());
    }
    function handlePlayerStatus(text) {
        if (!session) return;
        let status = null;
        try { status = JSON.parse(text); } catch (error) {}
        const ours = status && status.source && status.source.indexOf("/Videos/" + session.item.Id + "/stream") >= 0;
        if (ours && status.ended) {
            session.positionTicks = session.item.RunTimeTicks || Math.round(status.duration * 10000);
            reportStopped();
        } else if (ours && status.duration > 0) {
            session.seen = true;
            reportProgress(status);
        } else if (session.seen || ++session.misses >= 3) {
            // Closed, stopped or replaced by another video: keep the last position.
            reportStopped();
        }
    }
    FileView {
        id: requestFile
        path: root.requestPath
        blockWrites: true
        printErrors: false
    }
    Process {
        id: playerOpen
        property bool retried: false
        command: ["quickshell", "ipc", "-p", root.playerConfig, "call", "video-player", "openRequest", root.requestPath]
        onExited: code => {
            if (code === 0) return;
            if (retried) { snackbar.show("Alvarium Player could not be opened."); return; }
            retried = true;
            playerLaunch.running = true;
        }
    }
    // Cold-starts the player through the shared launcher, then retries the request.
    Process {
        id: playerLaunch
        command: [root.configRoot + "/scripts/video-player"]
        onExited: code => { if (code === 0) playerOpen.running = true; else snackbar.show("Alvarium Player could not be started."); }
    }
    Timer {
        interval: 10000
        repeat: true
        running: !!root.session
        onTriggered: {
            if (root.session.embedded) { if (root.playerOpen) root.reportEmbedded(); }
            else if (!playerStatus.running) playerStatus.running = true;
        }
    }
    function reportEmbedded() {
        if (!session || !player || player.reached < 0) return;
        session.seen = true;
        reportProgress({position: player.reached, playing: player.media.playing});
    }
    function playerClosed(positionMs, ended) {
        if (session && session.embedded) {
            // Never loaded: report where it started (or last reached), not 0:00.
            if (ended) session.positionTicks = session.item.RunTimeTicks || Math.round(positionMs * 10000);
            else if (positionMs >= 0) session.positionTicks = Math.round(positionMs * 10000);
            reportStopped();
        }
        // Back to where the person was.
        if (tvMode && tvLoader.item) tvLoader.item.focusPage();
        else if (pageLoader.item) pageLoader.item.forceActiveFocus();
    }
    Process {
        id: playerStatus
        command: ["quickshell", "ipc", "-p", root.playerConfig, "call", "video-player", "status"]
        stdout: StdioCollector { id: statusText }
        onExited: code => root.handlePlayerStatus(code === 0 ? statusText.text : "")
    }
    // Give the server a moment to record the stop before re-reading progress.
    Timer { id: refreshDelay; interval: 600; onTriggered: root.refreshPage() }

    IpcHandler {
        target: "jellyfin"
        function open(): void { window.visible = true; window.requestActivate(); }
        function status(): string {
            return JSON.stringify({state: api.state, layout: api.layout, tvMode: root.tvMode, server: api.serverUrl, user: api.userName, tokenBackend: api.tokenBackend,
                views: root.views.map(view => view.Name), page: root.page.kind, title: root.pageTitle, depth: root.stack.length,
                playing: root.session ? root.session.item.Name : "", embedded: root.playerOpen});
        }
        function showLibrary(index: int): void { if (index >= 0 && index <= root.views.length) root.showRoot(index); }
        function openFirst(): void {
            const item = root.currentPage();
            const list = item && item.items ? item.items : item && item.resume && item.resume.length ? item.resume
                : item && item.latest ? [].concat(...item.latest.map(shelf => shelf.items)) : [];
            if (list.length) root.openItem(list[0]);
        }
        function back(): void { root.back(); }
        // Plays the first title on the page (Continue watching on Home), for tests.
        function playFirst(): void {
            const item = root.currentPage();
            const list = item && item.items ? item.items.filter(entry => !entry.IsFolder) : item && item.resume && item.resume.length ? item.resume : [];
            if (list.length) root.play(list[0], false);
        }
        function setLayout(mode: string): void { if (["auto", "desktop", "tv"].includes(mode)) root.setLayout(mode); }
        // What the TV layout's highlight is on, for tests and debugging.
        function tvFocus(): string {
            const shell = tvLoader.item;
            if (!shell) return "{}";
            const page = shell.page;
            let highlighted = "";
            if (shell.barFocused) highlighted = shell.stop < shell.tabs.length ? shell.tabs[shell.stop].text : ["search", "layout"][shell.stop - shell.tabs.length];
            else if (page && page.current !== undefined) highlighted = page.current ? page.current.Name : "";
            else if (page && page.keyboard && page.items) highlighted = page.items[page.currentIndex !== undefined ? page.currentIndex : 0]?.Name ?? "";
            return JSON.stringify({page: root.page.kind, bar: shell.barFocused, highlighted: highlighted, zone: page && page.zone !== undefined ? page.zone : "",
                backdrop: page && page.heroSource !== undefined ? page.heroSource.length > 0 : null});
        }
        // The built-in player's state, for tests and debugging.
        function player(): string {
            const media = root.player ? root.player.media : null;
            return JSON.stringify(!media ? {open: false, loaded: playerLoader.status === Loader.Ready, error: playerLoader.status === Loader.Error}
                : {open: root.playerOpen, title: root.player.title, position: media.position, duration: media.duration, playing: media.playing,
                   loading: media.loading, error: media.errorString, zone: root.player.zone, controls: root.player.controlsVisible,
                   subtitles: root.player.subtitleTracks.length, audio: root.player.audioTracks.length});
        }
        function closePlayer(): void { if (root.player) root.player.close(false); }
        function togglePause(): void { if (root.playerOpen) root.player.togglePlayback(); }
        function seek(milliseconds: int): void { if (root.playerOpen) root.player.media.position = milliseconds; }
        function layout(): string { return JSON.stringify({layout: api.layout, tvMode: root.tvMode, fullScreen: root.fullScreen, scale: Units.scale}); }
        function capture(path: string): void { content.grabToImage(result => result.saveToFile(path)); }
    }

    Controls.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(1280); height: Units.dp(800)
        minimumWidth: Units.dp(560); minimumHeight: Units.dp(480)
        title: "Alvarium Jellyfin"
        property bool fullScreenAsked: false
        color: UI.Theme.surface
        font: Typography.body.medium.font
        palette.window: UI.Theme.surfaceContainerHigh
        palette.windowText: UI.Theme.onSurface
        palette.text: UI.Theme.onSurface
        palette.base: UI.Theme.surfaceContainerHighest
        palette.highlight: UI.Theme.primary
        palette.highlightedText: UI.Theme.onPrimary

        Shortcut { sequences: ["Alt+Left", "Back"]; enabled: !root.playerOpen; onActivated: root.back() }
        Shortcut { sequence: "Escape"; enabled: !root.playerOpen && root.stack.length > 1 && !search.editing && !(tvLoader.item && tvLoader.item.search.editing); onActivated: root.back() }
        Shortcut { sequence: "Ctrl+F"; enabled: !root.playerOpen && api.state === "ready"; onActivated: root.tvMode && tvLoader.item ? tvLoader.item.search.open() : search.open() }
        Shortcut { sequence: "F5"; enabled: !root.playerOpen; onActivated: root.refreshPage() }
        Shortcut { sequence: "F11"; onActivated: root.playerOpen ? root.player.toggleFullScreen() : root.toggleFullScreen() }
        Shortcut { sequence: "Backspace"; enabled: !root.playerOpen && root.tvMode && root.stack.length > 1 && !(tvLoader.item && tvLoader.item.search.editing); onActivated: root.back() }
        // The TV layout opens full screen; asking before the window is mapped is ignored.
        Timer { interval: 250; running: window.visible && api.layout === "tv" && !root.fullScreen && !window.fullScreenAsked; onTriggered: { window.fullScreenAsked = true; window.showFullScreen(); } }

        Item {
            id: content
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: UI.Theme.surface }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.BackButton
                onClicked: root.back()
            }

            UI.Reveal {
                anchors.fill: parent
                shown: api.state === "ready" && !root.tvMode
                hiddenScale: 0.98
                UI.ListDetailScaffold {
                    id: scaffold
                    anchors.fill: parent
                    contentMargin: 0
                    paneSpacing: 0
                    listPaneWidth: navigation.implicitWidth
                    listTitle: "Jellyfin"
                    detailTitle: root.pageTitle
                    detailKey: root.pageKey
                    listContent: UI.NavigationRail {
                        id: navigation
                        anchors.fill: parent
                        destinations: [{text: "Home", icon: "home"}].concat(root.views.map(view => ({text: view.Name, icon: root.iconFor(view)})))
                        currentIndex: root.railIndex
                        showMenu: scaffold.expanded
                        variant: UI.LayoutTokens.isExpanded(scaffold.width) ? "collapsed" : "expanded"
                        onActivated: index => root.showRoot(index)
                        footer: Column {
                            spacing: Spacing.space100
                            UI.AppBarIconButton { id: desktopLayoutButton; symbol: "tv"; accessibleName: "Layout"; onClicked: root.showLayoutMenu(desktopLayoutButton) }
                            UI.AppBarIconButton { symbol: "refresh"; accessibleName: "Refresh"; onClicked: { root.loadViews(); root.refreshPage(); } }
                            UI.AppBarIconButton { symbol: "logout"; accessibleName: "Sign out of " + api.serverName; onClicked: api.signOut() }
                        }
                    }
                    detailContent: ColumnLayout {
                        anchors.fill: parent
                        spacing: 0
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.margins: Spacing.space200
                            Layout.leftMargin: Spacing.space300
                            spacing: Spacing.space100
                            UI.Reveal {
                                Layout.preferredWidth: shown ? Units.dp(40) : 0
                                Layout.preferredHeight: Units.dp(40)
                                shown: root.stack.length > 1
                                speed: "fast"
                                Behavior on Layout.preferredWidth { NumberAnimation { duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
                                UI.AppBarIconButton { anchors.centerIn: parent; symbol: "arrow_back"; accessibleName: "Back"; onClicked: root.back() }
                            }
                            UI.TypeText {
                                Layout.fillWidth: true
                                text: root.page.kind === "item" ? "" : root.pageTitle
                                typescale: Typography.headline.medium
                                color: UI.Theme.onSurface
                                elide: Text.ElideRight
                            }
                            UI.Search {
                                id: search
                                Layout.preferredWidth: Units.dp(360)
                                Layout.minimumWidth: 0
                                placeholderText: "Search " + api.serverName
                                filterSuggestions: false
                                busy: root.searchPending
                                suggestions: root.searchSuggestions
                                onTextChanged: root.searchFor(text)
                                onSearchRequested: root.searchFor(text)
                                onResultActivated: result => { close(); clear(); root.openItem(result.item); }
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Loader {
                                id: pageLoader
                                anchors.fill: parent
                                readonly property string key: root.pageKey
                                onKeyChanged: load()
                                Component.onCompleted: load()
                                function load() {
                                    // The TV layout has its own pages.
                                    if (root.tvMode) { source = ""; return; }
                                    if (api.state !== "ready" && !item) return;
                                    const entry = root.page;
                                    if (entry.kind === "home") setSource("HomePage.qml", {api: api, views: Qt.binding(() => root.views)});
                                    else if (entry.kind === "library") setSource("LibraryPage.qml", {api: api, folder: entry.item});
                                    else setSource("ItemPage.qml", {api: api, seed: entry.item});
                                }
                                Connections {
                                    target: api
                                    function onStateChanged() { if (api.state === "ready" && !pageLoader.item) pageLoader.load(); }
                                }
                                Connections {
                                    target: root
                                    function onTvModeChanged() { pageLoader.load(); }
                                }
                            }
                            Connections {
                                target: pageLoader.item
                                ignoreUnknownSignals: true
                                function onOpenItem(item) { root.openItem(item); }
                                function onPlayItem(item, fromStart) { root.play(item, fromStart === true); }
                            }
                        }
                    }
                }
            }

            UI.Reveal {
                anchors.fill: parent
                shown: api.state === "ready" && root.tvMode
                hiddenScale: 0.98
                Loader {
                    id: tvLoader
                    objectName: "tvLoader"
                    anchors.fill: parent
                    active: root.tvMode && api.state === "ready"
                    focus: active
                    sourceComponent: Component {
                        TvShell {
                            client: root
                            api: api
                            focus: true
                            onLayoutRequested: anchor => root.showLayoutMenu(anchor)
                        }
                    }
                }
            }

            UI.Menu {
                id: layoutMenu
                objectName: "layoutMenu"
                UI.MenuItem { text: "Automatic"; supportingText: "TV layout while full screen"; leadingIcon: "auto_awesome"; checkable: true; checked: api.layout === "auto"; onTriggered: root.setLayout("auto") }
                UI.MenuItem { text: "Desktop"; leadingIcon: "desktop_windows"; checkable: true; checked: api.layout === "desktop"; onTriggered: root.setLayout("desktop") }
                UI.MenuItem { text: "TV"; supportingText: "Big and full screen, for the sofa"; leadingIcon: "tv"; checkable: true; checked: api.layout === "tv"; onTriggered: root.setLayout("tv") }
                UI.MenuSeparator {}
                UI.MenuItem { text: root.fullScreen ? "Leave full screen" : "Full screen"; leadingIcon: root.fullScreen ? "fullscreen_exit" : "fullscreen"; trailingText: "F11"; onTriggered: root.toggleFullScreen() }
            }

            UI.Reveal {
                anchors.fill: parent
                shown: api.state === "signedOut"
                hiddenScale: 0.96
                SignInPage {
                    id: signIn
                    anchors.fill: parent
                    api: api
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: api.state === "offline"
                spacing: Spacing.space200
                UI.MaterialIcon { Layout.alignment: Qt.AlignHCenter; icon: "cloud_off"; iconSize: Units.dp(48); color: UI.Theme.onSurfaceVariant }
                UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: "Can't reach " + api.serverName; typescale: Typography.title.large; color: UI.Theme.onSurface }
                UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: api.serverUrl; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    UI.Button { text: "Sign out"; variant: "text"; onClicked: api.signOut() }
                    UI.Button { text: "Try again"; variant: "filled"; onClicked: api.restore() }
                }
            }
            UI.LoadingIndicator {
                anchors.centerIn: parent
                visible: api.state === "restoring"
                running: visible
            }
            // The built-in player, over everything else while a video is open.
            Loader {
                id: playerLoader
                objectName: "playerLoader"
                anchors.fill: parent
                z: 10
                property var pending: null
                active: root.playerWanted
                visible: root.playerOpen
                source: "JellyfinPlayer.qml"
                onLoaded: {
                    item.window = window;
                    item.closed.connect(root.playerClosed);
                    if (pending) { item.start(pending.url, pending.options); pending = null; }
                }
                onStatusChanged: if (status === Loader.Error && pending) {
                    // No mpv component (launched without it): hand the video to Alvarium Player.
                    console.warn("Alvarium Jellyfin: the built-in player did not load; using Alvarium Player.");
                    pending = null;
                    const item = root.session ? root.session.item : null;
                    if (root.session) { root.session.embedded = false; root.session = null; }
                    if (item) root.play(item, false);
                }
            }
            UI.Snackbar { id: snackbar; z: 11 }
        }
    }

    function showLayoutMenu(anchor) { layoutMenu.popup(anchor, 0, anchor.height); }

    // Debounced server search, shared by both layouts' search fields.
    property string searchQuery: ""
    readonly property bool searchPending: searchRequest.pending
    readonly property var searchSuggestions: searchRequest.results.map(item => ({
        text: item.Name,
        supportingText: [item.Type === "Episode" ? item.SeriesName : ({Movie: "Movie", Series: "Series", BoxSet: "Collection"})[item.Type] || item.Type, item.ProductionYear].filter(Boolean).join(" · "),
        icon: item.Type === "Series" || item.Type === "Episode" ? "tv" : item.Type === "BoxSet" ? "video_library" : "movie",
        item: item
    }))
    function searchFor(text) { searchQuery = text; searchRequest.restart(); }
    Timer {
        id: searchRequest
        property var results: []
        property bool pending: false
        interval: 300
        onTriggered: {
            const query = root.searchQuery.trim();
            if (query.length < 2) { results = []; return; }
            pending = true;
            api.get("/Items", {userId: api.userId, searchTerm: query, recursive: true, limit: 24,
                includeItemTypes: "Movie,Series,Episode,BoxSet", fields: "ProductionYear"}, (error, result) => {
                if (root.searchQuery.trim() !== query) return;
                pending = false;
                results = !error && result ? result.Items : [];
            });
        }
    }
}
