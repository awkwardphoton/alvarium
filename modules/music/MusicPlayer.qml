pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import QtMultimedia
import QtCore
import Quickshell
import Quickshell.Io
import "../.."
import "../bar"
import "../player" as Player
import "../../components" as UI
import "Playlists.js" as PlaylistStore
import "Queue.js" as QueueStore

Scope {
    id: root
    property url preferencesLocation: "file://"+Quickshell.env("HOME")+"/.config/alvarium/music-preferences.ini"
    property bool scanOnStart:true
    property bool artistImagesEnabled:true
    ArtistImages {id:artistPortraits;enabled:root.artistImagesEnabled;artists:root.tracks.map(track=>track.artist)}
    property string mprisServiceName:"NebulaMusic"
    property string ipcTarget:"music-player"
    readonly property var songContextMenu:songActions
    readonly property var groupContextMenu:groupActions
    readonly property var playlistContextMenu:playlistActions
    readonly property var applicationWindow:window
    MusicTheme { artwork:root.currentTrack?.art || "" }
    property string page: "Artists"
    readonly property var navigationDestinations: [
        {text: "Artists", icon: "artist"},
        {text: "Albums", icon: "album"},
        {text: "Songs", icon: "music_note"},
        {text: "Favourites", icon: "favorite"},
        {text: "Playlists", icon: "queue_music"}
    ]
    onPageChanged: musicNavigation.currentIndex = navigationDestinations.findIndex(item => item.text === page)
    property string selectedGroup: ""
    property string selectedPlaylistId: ""
    readonly property var playlists: {
        try { const value = JSON.parse(preferences.playlistsJson); return Array.isArray(value) ? value : []; }
        catch (error) { return []; }
    }
    readonly property var selectedPlaylist: playlists.find(item => item.id === selectedPlaylistId) || null
    readonly property bool playlistOverview: page === "Playlists" && !selectedPlaylist
    readonly property var filteredPlaylists: playlists.filter(item => !query || item.name.toLowerCase().includes(query.toLowerCase()))
    readonly property var orderedTracks: page === "Playlists" && selectedPlaylist
        ? selectedPlaylist.urls.map(url => tracks.find(track => track.url === url)).filter(track => !!track) : tracks
    readonly property string pageTitle: selectedPlaylist ? selectedPlaylist.name : selectedGroup ? selectedGroup.split("\n").pop() : page
    property string query: ""
    property var tracks: []
    property var queue: []
    property bool addingToQueue:false
    property int currentIndex: -1
    property bool shuffle: false
    property bool orderedShuffle:false
    onShuffleChanged:if(!shuffle)orderedShuffle=false
    property bool repeat: false
    property bool repeatTrack: false
    property string message: ""
    property string libraryNotice: ""
    property string scanStatus:""
    readonly property var favouriteUrls: {
        try { const value = JSON.parse(preferences.favouritesJson); return Array.isArray(value) ? value : []; }
        catch (error) { return []; }
    }
    readonly property var currentTrack: currentIndex >= 0 && currentIndex < queue.length ? queue[currentIndex] : null
    readonly property var filteredTracks: orderedTracks.filter(track => {
        if (page === "Favourites" && !root.favouriteUrls.includes(track.url)) return false;
        if (selectedGroup && (page === "Artists" ? track.artist : track.artist + "\n" + track.album) !== selectedGroup) return false;
        return !query || (track.title + " " + track.artist + " " + track.album).toLowerCase().includes(query.toLowerCase());
    })
    readonly property bool groupView: !selectedGroup && (page === "Artists" || page === "Albums")
    readonly property var groups: {
        const found = new Map();
        for (const track of filteredTracks) {
            const key = page === "Artists" ? track.artist : track.artist + "\n" + track.album;
            if (!found.has(key)) found.set(key, {key: key, name: page === "Artists" ? track.artist : track.album, artist: track.artist, art: page==="Artists" ? "" : track.art, count: 0});
            const entry = found.get(key);
            entry.count++;
            if (page!=="Artists" && !entry.art && track.art) entry.art = track.art;
        }
        return Array.from(found.values()).sort((a,b) => a.name.localeCompare(b.name));
    }
    Settings {
        id: preferences
        location:root.preferencesLocation
        category: "Music"
        property string folder: Quickshell.env("HOME") + "/Music"
        property string favouritesJson: "[]"
        property string playlistsJson: "[]"
    }
    Component.onCompleted: { ShellSettings.initialise(); libraryScan.running = root.scanOnStart; }
    function changePage(name) { page = name; selectedGroup = ""; selectedPlaylistId = ""; musicScaffold.showDetail(); }
    function playCollection(songs, random) {
        if(!songs.length)return;
        shuffle=random;
        orderedShuffle=random;
        queue=random ? QueueStore.shuffled(songs) : songs.slice();
        playQueue(0);
    }
    function enqueueTracks(songs, next) {
        if(!songs.length)return;
        const updated=queue.slice();
        const at=next ? Math.max(0,currentIndex+1) : updated.length;
        updated.splice(at,0,...songs);queue=updated;
        if(next && currentIndex<0)playQueue(0);
    }
    function showSongMenu(track, item, x, y, queueIndex) {
        songActions.track=track;
        songActions.queueIndex=queueIndex ?? -1;
        songActions.queueSnapshot=queue;
        songActions.playlistId=selectedPlaylistId;
        songActions.popup(item,x,y);
    }
    function showGroupMenu(group, item, x, y) {
        groupActions.artistName=group.artist;
        groupActions.kind=page==="Artists" ? "artist" : "album";
        groupActions.songs=tracks.filter(song=>(page==="Artists" ? song.artist : song.artist+"\n"+song.album)===group.key);
        groupActions.popup(item,x,y);
    }
    function showPlaylistMenu(playlist,item,x,y) {
        playlistActions.playlist=playlist;
        playlistActions.popup(item,x,y);
    }
    function revealTrack(track) {
        if(!track?.url)return;
        const folder=decodeURIComponent(track.url.replace(/^file:\/\//,""));
        Quickshell.execDetached([decodeURIComponent(Qt.resolvedUrl("../../scripts/file-explorer").toString().replace(/^file:\/\//,"")),folder.slice(0,folder.lastIndexOf("/"))]);
    }
    function playTrack(index) {
        if(addingToQueue) { if(index>=0 && index<filteredTracks.length) queue=queue.concat([filteredTracks[index]]);return; }
        orderedShuffle=false;
        queue = filteredTracks.slice();
        playQueue(index);
    }
    function playQueue(index) {
        if (index < 0 || index >= queue.length) return;
        currentIndex = index;
        player.source = queue[index].url;
        player.play();
    }
    function moveQueue(from, to) {
        const result=QueueStore.move(queue,currentIndex,from,to);queue=result.items;currentIndex=result.index;
    }
    function removeQueue(index) {
        const playing=player.playbackState===MediaPlayer.PlayingState;
        const result=QueueStore.remove(queue,currentIndex,index);queue=result.items;currentIndex=result.index;
        if(result.restart) { if(currentIndex<0) { player.stop();player.source=""; } else { player.source=queue[currentIndex].url;if(playing)player.play(); } }
    }
    function clearQueue() { player.stop();player.source="";queue=[];currentIndex=-1; }
    function next() {
        if (!queue.length) return;
        if (shuffle && !orderedShuffle && queue.length > 1) playQueue((currentIndex + 1 + Math.floor(Math.random() * (queue.length - 1))) % queue.length);
        else if (currentIndex + 1 < queue.length) playQueue(currentIndex + 1);
        else if (repeat) playQueue(0);
    }
    function togglePlayback() {
        if (!currentTrack && queue.length) playQueue(0);
        else if (!currentTrack && filteredTracks.length) playTrack(0);
        else if (player.playbackState === MediaPlayer.PlayingState) player.pause();
        else player.play();
    }
    function favourite(url) {
        preferences.favouritesJson = JSON.stringify(root.favouriteUrls.includes(url)
            ? root.favouriteUrls.filter(item => item !== url) : root.favouriteUrls.concat([url]));
    }
    function playlistName(id, name, songUrl) {
        const result = PlaylistStore.saveName(playlists, id, name, songUrl, Date.now().toString(36) + Math.random().toString(36).slice(2,8));
        preferences.playlistsJson = JSON.stringify(result.values);
        return result.id;
    }
    function requestPlaylist(songUrl) {
        playlistNameDialog.editingId = ""; playlistNameDialog.songUrl = songUrl || "";
        playlistNameDialog.songUrls = []; playlistNameField.text = ""; playlistNameDialog.open();
    }
    function addToPlaylist(id, url) { preferences.playlistsJson = JSON.stringify(PlaylistStore.add(playlists, id, url)); }
    function removeFromPlaylist(url) { preferences.playlistsJson = JSON.stringify(PlaylistStore.remove(playlists, selectedPlaylistId, url)); }
    function moveInPlaylist(url, offset) { preferences.playlistsJson = JSON.stringify(PlaylistStore.move(playlists, selectedPlaylistId, url, offset)); }
    function timeLabel(ms) {
        const seconds = Math.max(0, Math.floor(ms / 1000));
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }
    Process {
        id: libraryScan
        command: [decodeURIComponent(Qt.resolvedUrl("../../scripts/music-library").toString().replace("file://", "")), preferences.folder, "--stream"]
        onRunningChanged:if(running){root.scanStatus="Checking music library…";root.message="";}
        stdout:SplitParser {
            onRead:line=>{
                try {
                    const data=JSON.parse(line);
                    if(data.type==="progress")root.scanStatus="Reading music: "+data.processed+" of "+data.total;
                    else if(data.type==="library"){
                        root.tracks=data.tracks;
                        const byUrl=new Map(root.tracks.map(track=>[track.url,track]));
                        root.queue=root.queue.map(old=>byUrl.get(old.url)||old);
                        if(data.complete){root.scanStatus="";root.message=data.error || root.libraryNotice;}
                    }
                }catch(error){root.message="Could not read the music library.";}
            }
        }
        onExited: (code, status) => { if (code !== 0) root.message = "Library scan failed. Check that ffprobe and ffmpeg are installed."; }
    }
    MediaPlayer {
        id: player
        audioOutput: AudioOutput { id: audio; volume: 0.7 }
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) {
            if (root.repeat && root.repeatTrack) { position = 0; play(); }
            else root.next();
        }
        onErrorOccurred: (error, errorString) => root.message = errorString
    }
    Player.MprisService {
        serviceName: root.mprisServiceName
        identity: "Nebula Music Player"
        desktopEntry: "org.alvarium.Music"
        state: ({
            url: root.currentTrack?.url || "", title: root.currentTrack?.title || "",
            artist: root.currentTrack?.artist || "", album: root.currentTrack?.album || "",
            artUrl: root.currentTrack?.art || "", duration: player.duration, position: player.position,
            playbackStatus: player.playbackState === MediaPlayer.PlayingState ? "Playing"
                : player.playbackState === MediaPlayer.PausedState ? "Paused" : "Stopped",
            volume: audio.muted ? 0 : audio.volume, rate: player.playbackRate,
            shuffle: root.shuffle, loopStatus: root.repeat ? (root.repeatTrack ? "Track" : "Playlist") : "None",
            supportsQueue: true, CanGoNext: root.queue.length > 1 && (root.shuffle || root.repeat || root.currentIndex < root.queue.length - 1),
            CanGoPrevious: root.currentIndex > 0, CanPlay: !!root.currentTrack || root.filteredTracks.length > 0,
            CanPause: !!root.currentTrack, CanSeek: player.seekable
        })
        onCommand: (name, value) => {
            if (name === "Raise") { window.visible = true; window.requestActivate(); }
            else if (name === "PlayPause") root.togglePlayback();
            else if (name === "Play") { if (!root.currentTrack) root.playTrack(0); else player.play(); }
            else if (name === "Pause") player.pause();
            else if (name === "Stop") player.stop();
            else if (name === "Next" || name === "Previous") {
                const wasPlaying = player.playbackState === MediaPlayer.PlayingState;
                if (name === "Next") root.next(); else root.playQueue(Math.max(0, root.currentIndex - 1));
                if (!wasPlaying) player.pause();
            }
            else if (name === "Seek") {
                const target = player.position + value;
                if (target > player.duration) root.next(); else player.position = Math.max(0, target);
            }
            else if (name === "SetPosition") player.position = value;
            else if (name === "SetVolume") { audio.muted = false; audio.volume = value; }
            else if (name === "SetRate") player.playbackRate = value;
            else if (name === "SetShuffle") root.shuffle = value;
            else if (name === "SetLoopStatus") { root.repeat = value !== "None"; root.repeatTrack = value === "Track"; }
        }
    }
    component IconButton: UI.AppBarIconButton {}
    component Artwork: MusicArtwork {}
    IpcHandler {
        target:root.ipcTarget
        function open(): void { window.visible = true; window.requestActivate(); }
        function capture(path: string): void { content.grabToImage(result => result.saveToFile(path)); }
        function editMetadata(url: string): void {
            const track = url ? root.tracks.find(item => item.url === url) : root.currentTrack || root.tracks[0];
            if (track) metadataEditor.openTrack(track);
        }
        function captureMetadata(path: string): void { metadataEditor.contentItem.grabToImage(result => result.saveToFile(path)); }
        function closeMetadata(): void { if (!metadataEditor.busy) metadataEditor.close(); }
        function library(folder: string): void { if (!libraryScan.running) { preferences.folder = folder; libraryScan.running = true; } }
        function play(index: int): void { root.playTrack(index); }
        function pause(): void { player.pause(); }
        function seek(milliseconds: int): void { if (player.seekable) player.position = milliseconds; }
        function showPage(name: string): void { if (["Artists", "Albums", "Songs", "Favourites", "Playlists"].includes(name)) root.changePage(name); }
        function nowPlaying(open: bool): void { if(open)nowPlayingView.open();else nowPlayingView.close(); }
        function status(): string { return JSON.stringify({tracks: root.tracks.length, groups: root.groups.length, playing: player.playbackState === MediaPlayer.PlayingState, current: root.currentTrack, position: player.position, duration: player.duration, error: root.message}); }
    }
    Controls.ApplicationWindow {
        id: window
        objectName:"nebulaMusicWindow"
        visible: true
        width: Units.dp(1180); height: Units.dp(780)
        minimumWidth: Units.dp(360); minimumHeight: Units.dp(600)
        title: "Nebula Music Player"
        color: UI.Theme.surface
        font: Typography.body.medium.font
        palette.window: UI.Theme.surfaceContainerHigh
        palette.windowText: UI.Theme.onSurface
        palette.text: UI.Theme.onSurface
        palette.buttonText: UI.Theme.onSecondaryContainer
        palette.base: UI.Theme.surfaceContainerHighest
        palette.highlight: UI.Theme.primary
        palette.highlightedText: UI.Theme.onPrimary
        onClosing: player.stop()
        Shortcut { sequence: "Space"; enabled: !search.editing; onActivated: root.togglePlayback() }
        Shortcut { sequence: "Ctrl+F"; onActivated: search.open() }
        Shortcut { sequence: "Ctrl+O"; onActivated: folderPicker.open() }
        Item {
            id: content
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: UI.Theme.surface }
            UI.ListDetailScaffold {
                id: musicScaffold
                visible:!nowPlayingView.visible
                anchors { left: parent.left; right: parent.right; top: parent.top; bottom: playback.top }
                contentMargin: 0
                paneSpacing: 0
                listPaneWidth: musicNavigation.implicitWidth
                listTitle: "Nebula Music Player"
                detailTitle: root.pageTitle
                detailKey: root.page + root.selectedGroup + root.selectedPlaylistId
                onWidthClassChanged: Qt.callLater(() => {
                    musicNavigation.variant = UI.LayoutTokens.isExpanded(width) ? "collapsed" : "expanded";
                })
                listContent: UI.NavigationRail {
                    id: musicNavigation
                    anchors.fill: parent
                    destinations: root.navigationDestinations
                    showMenu: musicScaffold.expanded
                    variant: UI.LayoutTokens.isExpanded(musicScaffold.width) ? "collapsed" : "expanded"
                    onActivated: (index, destination) => root.changePage(destination.text)
                    footer: Column {
                        spacing: Spacing.space100
                        IconButton {
                            symbol: "folder_open"
                            accessibleName: libraryScan.running ? "Reading library" : "Choose music folder"
                            enabled: !libraryScan.running
                            onClicked: folderPicker.open()
                        }
                        IconButton {
                            symbol: "refresh"
                            accessibleName: "Refresh music library"
                            enabled: !libraryScan.running
                            onClicked: libraryScan.running = true
                        }
                    }
                }
                detailContent: ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: musicScaffold.expanded ? Spacing.space300 : Spacing.space200
                    spacing: Spacing.space200
                    RowLayout {
                        Layout.fillWidth: true
                        IconButton { visible: !!root.selectedGroup || !!root.selectedPlaylist; symbol: "arrow_back"; accessibleName: "Back"; onClicked: { root.selectedGroup = ""; root.selectedPlaylistId = ""; } }
                        ColumnLayout {
                            visible: musicScaffold.expanded
                            spacing: Spacing.space50
                            UI.TypeText { text: root.pageTitle; typescale: Typography.headline.large; color: UI.Theme.onSurface }
                            UI.TypeText { text: root.playlistOverview ? root.playlists.length + " playlists" : root.groupView ? root.groups.length + " " + root.page.toLowerCase() : root.filteredTracks.length + " songs"; typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                        }
                        Item { Layout.fillWidth: true }
                        UI.Button {text:"Shuffle all";symbol:"shuffle";variant:"tonal";enabled:root.tracks.length>0;onClicked:root.playCollection(root.tracks,true)}
                        IconButton { visible: root.page === "Playlists"; symbol: "playlist_add"; accessibleName: "Create playlist"; onClicked: root.requestPlaylist("") }
                        UI.Search {
                            id: search
                            Layout.preferredWidth: Units.dp(360)
                            Layout.fillWidth: !musicScaffold.expanded
                            Layout.minimumWidth: 0
                            placeholderText: "Search your music"
                            busy: libraryScan.running
                            statusText: libraryScan.running ? "Scanning music library…" : ""
                            filterSuggestions: false
                            suggestions: root.playlistOverview
                                ? root.filteredPlaylists.map(item => ({text:item.name, icon:"queue_music", playlistId:item.id}))
                                : root.groupView
                                    ? root.groups.map(item => ({text:item.name, supportingText:item.count + " songs", icon:root.page === "Artists" ? "artist" : "album", groupKey:item.key}))
                                    : root.filteredTracks.map(item => ({text:item.title, supportingText:item.artist + " · " + item.album, icon:"music_note", url:item.url}))
                            onTextChanged: root.query = text
                            onSearchRequested: close()
                            onResultActivated: result => {
                                if (result.playlistId) { clear(); root.selectedPlaylistId = result.playlistId; }
                                else if (result.groupKey) { clear(); root.selectedGroup = result.groupKey; }
                                else root.playTrack(root.filteredTracks.findIndex(track => track.url === result.url));
                            }
                        }
                    }
                    RowLayout {
                        visible:root.addingToQueue;Layout.fillWidth:true
                        UI.TypeText { Layout.fillWidth:true;text:"Select songs to add to the queue";typescale:Typography.body.medium }
                        UI.Button { text:"Done";onClicked: { root.addingToQueue=false;nowPlayingView.open(); } }
                    }
                    UI.TypeText { visible: !!root.message || (libraryScan.running && !!root.scanStatus); Layout.fillWidth: true; text: root.message || root.scanStatus; wrapMode: Text.Wrap; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
                    Item {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Item {
                            anchors.fill: parent
                            Flickable {
                                id: libraryView
                                anchors.fill: parent; clip: true
                                contentWidth: width
                                contentHeight: root.playlistOverview ? playlistList.implicitHeight : root.groupView ? artworkGrid.implicitHeight : songList.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds
                                GridLayout {
                                    id: artworkGrid
                                    visible: root.groupView
                                    readonly property real cellWidth: (libraryView.width - (columns - 1) * columnSpacing) / columns
                                    width: Math.max(0, Math.min(columns, root.groups.length) * (cellWidth + columnSpacing) - columnSpacing)
                                    columns: Math.max(2, Math.floor(libraryView.width / Units.dp(152)))
                                    columnSpacing: Spacing.space250; rowSpacing: Spacing.space300
                                    Repeater {
                                        model: root.groupView ? root.groups : []
                                        delegate: UI.Card {
                                            id: albumButton
                                            objectName:"nebulaGroup-"+modelData.key
                                            interactive: true
                                            variant: "outlined"
                                            color: "transparent"
                                            border.width: 0
                                            horizontalPadding: 0
                                            verticalPadding: 0
                                            required property var modelData
                                            Layout.preferredWidth: artworkGrid.cellWidth
                                            Layout.minimumWidth: 0
                                            Layout.maximumWidth: artworkGrid.cellWidth
                                            implicitHeight: tileColumn.implicitHeight
                                            Accessible.name: modelData.name
                                            onClicked: root.selectedGroup = modelData.key
                                            TapHandler { acceptedButtons:Qt.RightButton; onTapped:point=>root.showGroupMenu(albumButton.modelData,albumButton,point.position.x,point.position.y) }
                                            Keys.onPressed:event=>{if(event.key===Qt.Key_Menu || (event.key===Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))){root.showGroupMenu(albumButton.modelData,albumButton,0,albumButton.height);event.accepted=true;}}
                                            property Item menuButton: IconButton {
                                                parent: albumButton
                                                anchors.right: parent.right; anchors.top: parent.top; z: 2
                                                symbol: "more_vert"; accessibleName: "Actions for " + albumButton.modelData.name
                                                onClicked: {
                                                    root.showGroupMenu(albumButton.modelData,albumButton,albumButton.width,Units.dp(40));
                                                }
                                            }
                                            ColumnLayout {
                                                id: tileColumn
                                                Layout.fillWidth: true
                                                spacing: Spacing.space100
                                                Artwork { Layout.fillWidth: true; Layout.preferredHeight: width; source:root.page==="Artists" ? (artistPortraits.images[albumButton.modelData.artist]?.image ?? "") : albumButton.modelData.art;placeholderIcon:root.page==="Artists" ? "artist" : "album" }
                                                UI.TypeText { Layout.fillWidth: true; text: albumButton.modelData.name; typescale: Typography.label.large; color: UI.Theme.onSurface; elide: Text.ElideRight }
                                                UI.TypeText { Layout.fillWidth: true; text: albumButton.modelData.count + " songs"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                                            }
                                        }
                                    }
                                }
                                UI.Lists {
                                    id: playlistList
                                    visible: root.playlistOverview
                                    width: libraryView.width
                                    Repeater {
                                        model: root.playlistOverview ? root.filteredPlaylists : []
                                        delegate: UI.ListItem {
                                            id: playlistRow
                                            objectName:"nebulaPlaylist-"+modelData.id
                                            required property var modelData
                                            text: modelData.name
                                            leadingIcon: "queue_music"
                                            supportingText: modelData.urls.length + " songs"
                                            onClicked: { search.clear(); root.selectedPlaylistId = modelData.id; }
                                            TapHandler { acceptedButtons:Qt.RightButton; onTapped:point=>root.showPlaylistMenu(playlistRow.modelData,playlistRow,point.position.x,point.position.y) }
                                            Keys.onPressed:event=>{if(event.key===Qt.Key_Menu || (event.key===Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))){root.showPlaylistMenu(playlistRow.modelData,playlistRow,0,playlistRow.height);event.accepted=true;}}
                                            trailing: RowLayout {
                                                IconButton { symbol: "edit"; accessibleName: "Rename playlist"; onClicked: { playlistNameDialog.editingId = playlistRow.modelData.id; playlistNameDialog.songUrl = ""; playlistNameField.text = playlistRow.modelData.name; playlistNameDialog.open(); } }
                                                IconButton { symbol: "delete"; accessibleName: "Delete playlist"; onClicked: { deletePlaylistDialog.playlistId = playlistRow.modelData.id; deletePlaylistDialog.open(); } }
                                            }
                                        }
                                    }
                                }
                                UI.Lists {
                                    id: songList
                                    visible: !root.groupView && !root.playlistOverview
                                    width: libraryView.width
                                    Repeater {
                                        model: root.groupView || root.playlistOverview ? [] : root.filteredTracks
                                        delegate: UI.ListItem {
                                            id: song
                                            objectName:"nebulaSong"+index
                                            required property var modelData
                                            required property int index
                                            text: modelData.title
                                            supportingText: modelData.artist + " · " + modelData.album
                                            imageSource: modelData.art
                                            leadingIcon: "music_note"
                                            checked: root.currentTrack?.url === modelData.url
                                            trailing: RowLayout {
                                                UI.TypeText { text: root.timeLabel(song.modelData.duration * 1000); typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                                                IconButton { symbol: "more_vert"; accessibleName: "Song actions"; onClicked:root.showSongMenu(song.modelData,song,song.width,0) }
                                                IconButton { visible: window.width >= Units.dp(760); symbol: "favorite"; checkable: true; checked: root.favouriteUrls.includes(song.modelData.url); accessibleName: checked ? "Remove from favourites" : "Add to favourites"; onToggled: root.favourite(song.modelData.url) }
                                            }
                                            TapHandler { acceptedButtons:Qt.RightButton; onTapped:point=>root.showSongMenu(song.modelData,song,point.position.x,point.position.y) }
                                            Keys.onPressed:event=>{if(event.key===Qt.Key_Menu || (event.key===Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))){root.showSongMenu(song.modelData,song,0,song.height);event.accepted=true;}}
                                            onClicked: root.playTrack(index)
                                        }
                                    }
                                }
                            }
                        }
                        UI.ScrollBar { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; flickable: libraryView }
                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width
                            visible: !libraryScan.running && (root.playlistOverview ? root.filteredPlaylists.length === 0 : root.filteredTracks.length === 0)
                            spacing: Spacing.space200
                            UI.MaterialIcon { Layout.alignment: Qt.AlignHCenter; icon: "library_music"; iconSize: Units.dp(64); color: UI.Theme.primary }
                            UI.TypeText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: root.playlistOverview ? "Make your first playlist" : root.selectedPlaylist ? "This playlist is empty" : root.tracks.length ? "No matching music" : "Your music, all together"; typescale: Typography.title.large; color: UI.Theme.onSurface }
                            UI.TypeText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: root.playlistOverview ? "Create a playlist, then add songs using their actions menu." : root.selectedPlaylist ? "Add songs from your library using their actions menu." : root.tracks.length ? "Try another search or library view." : "Choose a folder to browse artists, albums, and songs."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
                            UI.Button { Layout.alignment: Qt.AlignHCenter; visible: root.playlistOverview || (!root.tracks.length && !root.selectedPlaylist); text: root.playlistOverview ? "Create playlist" : "Choose music folder"; prominent: true; onClicked: { if (root.playlistOverview) root.requestPlaylist(""); else folderPicker.open(); } }
                        }
                        UI.LoadingIndicator { anchors.centerIn: parent; visible: libraryScan.running && root.tracks.length===0; running: visible }
                    }
                }
            }
            NowPlayingView {
                id:nowPlayingView
                anchors.left:parent.left;anchors.right:parent.right;anchors.top:parent.top;anchors.bottom:playback.top
                visible:false
                favouriteUrls:root.favouriteUrls
                onFavouriteRequested:url=>root.favourite(url)
                track:root.currentTrack;queue:root.queue;currentIndex:root.currentIndex;artworkOrigin:artworkButton
                onPlayRequested:index=>root.playQueue(index)
                onContextRequested:(index,item,x,y)=>{if(root.queue[index])root.showSongMenu(root.queue[index],item,x,y,index);}
                onRemoveRequested:index=>root.removeQueue(index)
                onMoveRequested:(from,to)=>root.moveQueue(from,to)
                onClearRequested:root.clearQueue()
                onAddRequested: { close();root.addingToQueue=true;root.changePage("Songs");search.forceActiveFocus(); }
            }
            Rectangle {
                id: playback
                objectName:"nebulaPlayback"
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                height: Units.dp(104); color: UI.Theme.surfaceContainerHigh
                RowLayout {
                    id:playbackLeft
                    objectName:"playbackLeft"
                    anchors.left:parent.left;anchors.leftMargin:Spacing.space200
                    anchors.verticalCenter:parent.verticalCenter
                    width:implicitWidth;height:implicitHeight;spacing:Spacing.space200
                    Controls.AbstractButton {
                        id:artworkButton
                        Layout.preferredWidth:Units.dp(window.width>=Units.dp(600)?64:48)
                        Layout.preferredHeight:Layout.preferredWidth
                        enabled:!!root.currentTrack;Accessible.name:"Open Now Playing and playback queue"
                        contentItem:Artwork { source:root.currentTrack?.art || "";iconSize:Units.dp(28) }
                        onClicked: { if(nowPlayingView.visible)nowPlayingView.close();else nowPlayingView.open(); }
                    }
                    ColumnLayout {
                        visible: window.width >= Units.dp(1000)
                        Layout.preferredWidth: Units.dp(window.width < Units.dp(1000) ? 140 : 190); spacing: Spacing.space50
                        UI.TypeText { Layout.fillWidth: true; text: root.currentTrack?.title || "Nothing playing"; typescale: Typography.label.large; color: UI.Theme.onSurface; elide: Text.ElideRight }
                        UI.TypeText { Layout.fillWidth: true; text: root.currentTrack?.artist || "Pick something you love"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant; elide: Text.ElideRight }
                    }
                }
                ColumnLayout {
                        id:playbackTransport
                        objectName:"playbackTransport"
                        anchors.horizontalCenter:parent.horizontalCenter
                        anchors.verticalCenter:parent.verticalCenter
                        width:Math.max(0,parent.width-2*(Math.max(playbackLeft.width,playbackRight.width)+2*Spacing.space200))
                        height:implicitHeight
                        spacing:0
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter; spacing: Spacing.space100
                            IconButton { visible: window.width >= Units.dp(600); symbol: "shuffle"; accessibleName: "Shuffle"; checkable: true; checked: root.shuffle; onToggled: root.shuffle = checked }
                            IconButton { symbol: "skip_previous"; accessibleName: "Previous"; enabled: root.currentIndex >= 0; onClicked: { if (player.position > 3000) player.position = 0; else root.playQueue(Math.max(0, root.currentIndex - 1)); } }
                            UI.IconButton {
                                objectName: "playPauseButton"
                                variant: "filled"
                                size: UI.IconButton.Small
                                symbol: player.playbackState === MediaPlayer.PlayingState ? "pause" : "play_arrow"
                                accessibleName: player.playbackState === MediaPlayer.PlayingState ? "Pause" : "Play"
                                enabled: !!root.currentTrack || root.filteredTracks.length > 0
                                onClicked: root.togglePlayback()
                            }
                            IconButton { symbol: "skip_next"; accessibleName: "Next"; enabled: !!root.currentTrack; onClicked: root.next() }
                            IconButton { visible: window.width >= Units.dp(600); symbol: root.repeatTrack && root.repeat ? "repeat_one" : "repeat"; accessibleName: root.repeatTrack && root.repeat ? "Repeat current song" : "Repeat queue"; checkable: true; checked: root.repeat; onToggled: { root.repeat = checked; if (!checked) root.repeatTrack = false; } }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: Spacing.space100
                            UI.TypeText { id:playbackPositionText; Layout.preferredWidth:Math.max(playbackPositionText.implicitWidth,playbackDurationText.implicitWidth);horizontalAlignment:Text.AlignRight; text: root.timeLabel(player.position); typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                            UI.Progress { Layout.fillWidth: true; Accessible.name: "Playback position"; stepSize: 5000; seek: true; stop: false; enabled: player.seekable; from: 0; to: Math.max(1, player.duration); value: player.position; onSeekRequested: value => player.position = value }
                            UI.TypeText { id:playbackDurationText; Layout.preferredWidth:Math.max(playbackPositionText.implicitWidth,playbackDurationText.implicitWidth);horizontalAlignment:Text.AlignLeft; text: root.timeLabel(player.duration); typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                        }
                    }
                RowLayout {
                    id:playbackRight
                    objectName:"playbackRight"
                    anchors.right:parent.right;anchors.rightMargin:Spacing.space200
                    anchors.verticalCenter:parent.verticalCenter
                    width:implicitWidth;height:implicitHeight;spacing:Spacing.space200
                    IconButton {objectName:"playbackFavourite";symbol:"favorite";enabled:!!root.currentTrack;checkable:true;checked:!!root.currentTrack && root.favouriteUrls.includes(root.currentTrack.url);accessibleName:checked ? "Remove current song from favourites" : "Favourite current song";onClicked:if(root.currentTrack)root.favourite(root.currentTrack.url)}
                    IconButton { visible:window.width>=Units.dp(800); symbol: audio.muted ? "volume_off" : "volume_up"; accessibleName: audio.muted ? "Unmute" : "Mute"; checkable: true; checked: audio.muted; onToggled: audio.muted = checked }
                    UI.Sliders { visible: window.width >= Units.dp(1100); Layout.preferredWidth: Units.dp(100); size: UI.Sliders.ExtraSmall; from: 0; to: 1; value: audio.volume; Accessible.name: "Volume"; onMoved: audio.volume = value }
                }
            }
        }
        MetadataEditor {
            id: metadataEditor
            onSaved: (url, backup) => {
                root.libraryNotice = "Tags saved. Original backed up at " + backup;
                root.message = root.libraryNotice;
                root.selectedGroup = "";
                libraryScan.running = true;
            }
        }
        UI.Dialog {
            id:portraitCredits
            property var info:({})
            title:"Artist image credits"
            supportingText:(info.credit || "Wikimedia Commons")+(info.license ? " · "+info.license : "")
            acceptText:"Close";rejectText:""
            UI.Button {text:"View image source";variant:"text";onClicked:Qt.openUrlExternally(portraitCredits.info.source)}
            UI.Button {text:"View MusicBrainz artist";variant:"text";onClicked:Qt.openUrlExternally(portraitCredits.info.artistUrl)}
        }
        UI.Menu {
            id:playlistActions
            objectName:"nebulaPlaylistActions"
            property var playlist:null
            readonly property var songs:playlist ? playlist.urls.map(url=>root.tracks.find(song=>song.url===url)).filter(song=>!!song) : []
            UI.MenuItem {text:"Play";leadingIcon:"play_arrow";enabled:playlistActions.songs.length>0;onTriggered:root.playCollection(playlistActions.songs,false)}
            UI.MenuItem {text:"Shuffle";leadingIcon:"shuffle";enabled:playlistActions.songs.length>0;onTriggered:root.playCollection(playlistActions.songs,true)}
            UI.MenuItem {text:"Play next";leadingIcon:"playlist_play";enabled:playlistActions.songs.length>0;onTriggered:root.enqueueTracks(playlistActions.songs,true)}
            UI.MenuItem {text:"Add to queue";leadingIcon:"queue_music";enabled:playlistActions.songs.length>0;onTriggered:root.enqueueTracks(playlistActions.songs,false)}
            UI.MenuItem {text:"Rename playlist";leadingIcon:"edit";onTriggered:{playlistNameDialog.editingId=playlistActions.playlist.id;playlistNameDialog.songUrl="";playlistNameField.text=playlistActions.playlist.name;playlistNameDialog.open();}}
            UI.MenuItem {text:"Delete playlist";leadingIcon:"delete";onTriggered:{deletePlaylistDialog.playlistId=playlistActions.playlist.id;deletePlaylistDialog.open();}}
        }
        UI.Menu {
            id: groupActions
            objectName:"nebulaGroupActions"
            property var songs: []
            property string kind: "album"
            property string artistName:""
            UI.MenuItem {text:"Play";leadingIcon:"play_arrow";enabled:groupActions.songs.length>0;onTriggered:root.playCollection(groupActions.songs,false)}
            UI.MenuItem {text:"Shuffle";leadingIcon:"shuffle";enabled:groupActions.songs.length>0;onTriggered:root.playCollection(groupActions.songs,true)}
            UI.MenuItem {text:"Play next";leadingIcon:"playlist_play";onTriggered:root.enqueueTracks(groupActions.songs,true)}
            UI.MenuItem {text:"Add to queue";leadingIcon:"queue_music";onTriggered:root.enqueueTracks(groupActions.songs,false)}
            UI.MenuItem {text:"Artist image credits";leadingIcon:"info";visible:groupActions.kind==="artist" && !!artistPortraits.images[groupActions.artistName]?.image;onTriggered:{portraitCredits.info=artistPortraits.images[groupActions.artistName];portraitCredits.open();}}
            UI.MenuItem { text: "Edit shared metadata and artwork"; leadingIcon: "edit"; onTriggered: metadataEditor.openGroup(groupActions.songs, groupActions.kind) }
            UI.MenuItem { text: "Add songs to playlist"; leadingIcon: "playlist_add"; onTriggered: { addPlaylistDialog.songUrl = ""; addPlaylistDialog.songUrls = groupActions.songs.map(song => song.url); addPlaylistDialog.open(); } }
        }
        UI.Menu {
            id: songActions
            objectName:"nebulaSongActions"
            property var track: null
            property int queueIndex:-1
            property var queueSnapshot:[]
            property string playlistId:""
            readonly property bool validQueue:queueIndex>=0 && root.queue===queueSnapshot
            UI.MenuItem {text:"Play";leadingIcon:"play_arrow";enabled:!!songActions.track && (songActions.queueIndex<0 || songActions.validQueue);onTriggered:{if(songActions.queueIndex>=0)root.playQueue(songActions.queueIndex);else {root.addingToQueue=false;const i=root.filteredTracks.findIndex(song=>song.url===songActions.track.url);if(i>=0)root.playTrack(i);else root.playCollection([songActions.track],false);}}}
            UI.MenuItem {text:"Play next";leadingIcon:"playlist_play";visible:songActions.queueIndex<0;onTriggered:root.enqueueTracks([songActions.track],true)}
            UI.MenuItem {text:"Add to queue";leadingIcon:"queue_music";visible:songActions.queueIndex<0;onTriggered:root.enqueueTracks([songActions.track],false)}
            UI.MenuItem {text:"Remove from queue";leadingIcon:"playlist_remove";visible:songActions.queueIndex>=0;enabled:songActions.validQueue;onTriggered:root.removeQueue(songActions.queueIndex)}
            UI.MenuItem {text:"Show in Files";leadingIcon:"folder_open";onTriggered:root.revealTrack(songActions.track)}
            font: Typography.label.large.font
            UI.MenuItem { text: "Edit metadata and album art"; leadingIcon: "edit"; onTriggered: metadataEditor.openTrack(songActions.track) }
            UI.MenuItem { text: "Add to playlist"; leadingIcon: "playlist_add"; onTriggered: { addPlaylistDialog.songUrls = []; addPlaylistDialog.songUrl = songActions.track.url; addPlaylistDialog.open(); } }
            UI.MenuItem { text: "Favourite"; leadingIcon: "favorite"; checkable: true; checked: !!songActions.track && root.favouriteUrls.includes(songActions.track.url); onTriggered: root.favourite(songActions.track.url) }
            UI.MenuItem { visible: songActions.playlistId.length>0 && songActions.queueIndex<0; text: "Move up in playlist"; leadingIcon: "arrow_upward"; onTriggered: preferences.playlistsJson=JSON.stringify(PlaylistStore.move(root.playlists,songActions.playlistId,songActions.track.url,-1)) }
            UI.MenuItem { visible: songActions.playlistId.length>0 && songActions.queueIndex<0; text: "Move down in playlist"; leadingIcon: "arrow_downward"; onTriggered: preferences.playlistsJson=JSON.stringify(PlaylistStore.move(root.playlists,songActions.playlistId,songActions.track.url,1)) }
            UI.MenuItem { visible: songActions.playlistId.length>0 && songActions.queueIndex<0; text: "Remove from playlist"; leadingIcon: "playlist_remove"; onTriggered: preferences.playlistsJson=JSON.stringify(PlaylistStore.remove(root.playlists,songActions.playlistId,songActions.track.url)) }
        }
        UI.Dialog {
            id: playlistNameDialog
            objectName: "playlistNameDialog"
            property var songUrls: []
            property string editingId: ""
            property string songUrl: ""
            title: editingId ? "Rename playlist" : "Create playlist"
            acceptText: "Save"
            acceptEnabled: playlistNameField.text.trim().length > 0
            UI.TextField { id: playlistNameField; objectName: "playlistNameField"; Layout.fillWidth: true; label: "Playlist name"; Accessible.name: "Playlist name" }
            onAccepted: {
                const id = root.playlistName(editingId, playlistNameField.text, songUrl);
                for (const url of songUrls) root.addToPlaylist(id, url);
                if (root.page === "Playlists") root.selectedPlaylistId = id;
            }
        }
        UI.Dialog {
            id: addPlaylistDialog
            objectName: "addPlaylistDialog"
            property var songUrls: []
            property string songUrl: ""
            title: "Add to playlist"
            acceptText: "Add"
            acceptEnabled: root.playlists.length > 0 && playlistChoice.currentIndex >= 0
            UI.ComboBox { id: playlistChoice; Layout.fillWidth: true; visible: root.playlists.length > 0; model: root.playlists.map(item => item.name); Accessible.name: "Playlist" }
            UI.Button { text: "New playlist…"; onClicked: { const url = addPlaylistDialog.songUrl; addPlaylistDialog.close(); root.requestPlaylist(url); playlistNameDialog.songUrls = addPlaylistDialog.songUrls; } }
            onAccepted: {
                for (const url of (songUrls.length ? songUrls : [songUrl])) root.addToPlaylist(root.playlists[playlistChoice.currentIndex].id, url);
            }
        }
        UI.Dialog {
            id: deletePlaylistDialog
            objectName: "deletePlaylistDialog"
            property string playlistId: ""
            title: "Delete this playlist?"
            supportingText: "This removes the playlist. Your music files are kept."
            acceptText: "Delete"
            onAccepted: { preferences.playlistsJson = JSON.stringify(root.playlists.filter(item => item.id !== playlistId)); if (root.selectedPlaylistId === playlistId) root.selectedPlaylistId = ""; }
        }
        Dialogs.FolderDialog { id: folderPicker; title: "Choose your music library"; onAccepted: { preferences.folder = decodeURIComponent(selectedFolder.toString().replace("file://", "")); libraryScan.running = true; } }
    }
}
