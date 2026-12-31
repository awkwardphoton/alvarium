pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import Quickshell.Io
import "../.."
import "../../components" as UI

UI.Dialog {
    id: root
    property var track: null
    property var targets: []
    property string scope: "song"
    readonly property bool bulk: scope !== "song"
    property var selectedFields: []
    function chooseField(key) { if (!selectedFields.includes(key)) selectedFields = selectedFields.concat([key]); }
    function openGroup(songs, kind) {
        if (!songs.length) return;
        openTrack(songs[0]); targets = songs; scope = kind;
        for (const pair of [[artistField,"artist"], [albumField,"album"], [dateField,"date"], [genreField,"genre"]]) {
            if (songs.some(song => (song[pair[1]] || "") !== (songs[0][pair[1]] || ""))) pair[0].text = "";
        }
    }
    function saveChanges() {
        const all = {title:titleField.text, artist:artistField.text, album:albumField.text, date:dateField.text, genre:genreField.text, tracknumber:trackField.text};
        const tags = {};
        for (const key of (bulk ? selectedFields : Object.keys(all))) tags[key] = all[key];
        run(bulk ? "save-bulk" : "save", {url:track.url, urls:targets.map(song => song.url), tags:tags, coverUrl:coverUrl, removeCover:removeCover});
    }
    property var matches: []
    property string coverUrl: ""
    property string previewArt: ""
    property bool removeCover: false
    property string statusText: ""
    property string operation: ""
    readonly property bool busy: worker.running
    signal saved(string url, string backup)
    parent: Controls.Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(Units.dp(640), parent ? parent.width - Units.dp(24) : Units.dp(640))
    height: Math.min(Units.dp(760), parent ? parent.height - Units.dp(24) : Units.dp(760))
    acceptText: busy ? "Working…" : "Save changes"
    acceptEnabled: !busy && !!track
    rejectEnabled: !busy
    closeOnAccept: false
    onAccepted: saveChanges()
    closePolicy: busy ? Controls.Popup.NoAutoClose : Controls.Popup.CloseOnEscape
    title: bulk ? "Edit " + scope + " metadata · " + targets.length + " songs" : "Edit song metadata"
    function openTrack(song) {
        scope = "song"; targets = [song]; selectedFields = [];
        track = song; matches = []; coverUrl = ""; previewArt = song.art || ""; removeCover = false; statusText = "";
        titleField.text = song.title || ""; artistField.text = song.artist === "Unknown artist" ? "" : song.artist;
        albumField.text = song.album === "Unknown album" ? "" : song.album;
        dateField.text = song.date || ""; genreField.text = song.genre || ""; trackField.text = song.track === "0" ? "" : song.track;
        open();
    }
    function run(action, payload) {
        if (busy) return;
        operation = action; statusText = action === "search" ? "Searching MusicBrainz…" : action === "cover" ? "Fetching album artwork…" : "Saving a backup and updating tags…";
        worker.command = [Qt.resolvedUrl("../../scripts/music-metadata").toString().replace("file://", ""), action, JSON.stringify(payload)];
        worker.running = true;
    }
    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (!data.ok) { root.statusText = data.error; return; }
                    if (root.operation === "search") {
                        root.matches = data.results;
                        root.statusText = data.results.length ? "Choose a match to fill the fields. Review them before saving." : "No matches found. Try editing the search title or artist.";
                    } else if (root.operation === "cover") {
                        root.coverUrl = data.coverUrl; root.previewArt = data.coverUrl; root.removeCover = false;
                        root.statusText = "Artwork downloaded. Review your changes before saving.";
                    } else { root.saved(data.url, data.backup); root.close(); }
                } catch (error) { root.statusText = "Could not read the metadata response."; }
            }
        }
        onExited: (code, status) => { if (code !== 0) root.statusText = "Metadata helper failed. Check its dependencies."; }
    }
    ColumnLayout {
        id: fields
        Layout.fillWidth: true
        spacing: Spacing.space150
        UI.TypeText { Layout.fillWidth: true; text: root.bulk ? "Selected shared fields and artwork apply to all " + root.targets.length + " songs. Titles and track numbers are preserved. Mixed fields appear empty; unchanged fields are kept. Originals are backed up first." : "Changes are written to this music file only when you save. The original is backed up first."; wrapMode: Text.Wrap; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
        GridLayout {
            Layout.fillWidth: true
            columns: root.width < Units.dp(520) ? 1 : 2
            columnSpacing: Spacing.space200
            rowSpacing: Spacing.space200
            MusicArtwork { Layout.preferredWidth: Units.dp(96); Layout.preferredHeight: Units.dp(96); source: root.previewArt; fillMode: Image.PreserveAspectFit }
            ColumnLayout {
                UI.Button { text: "Choose album art"; enabled: !root.busy; onClicked: artworkPicker.open() }
                UI.Button { visible: !!root.coverUrl || root.removeCover; text: "Keep current artwork"; enabled: !root.busy; onClicked: { root.coverUrl = ""; root.previewArt = root.track?.art || ""; root.removeCover = false; } }
                UI.Button { text: "Remove embedded art"; enabled: !root.busy; onClicked: { root.coverUrl = ""; root.previewArt = ""; root.removeCover = true; } }
            }
        }
        UI.TypeText { visible: !root.bulk; text: "Title"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.TextField { id: titleField; visible: !root.bulk; Layout.fillWidth: true; enabled: !root.busy; Accessible.name: "Song title" }
        UI.TypeText { text: "Artist"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.TextField { id: artistField; onTextEdited: root.chooseField("artist"); Layout.fillWidth: true; enabled: !root.busy; Accessible.name: "Artist" }
        UI.TypeText { text: "Album"; typescale: Typography.label.large; color: UI.Theme.onSurface }
        UI.TextField { id: albumField; onTextEdited: root.chooseField("album"); Layout.fillWidth: true; enabled: !root.busy; Accessible.name: "Album" }
        RowLayout {
            Layout.fillWidth: true
            UI.TextField { id: dateField; Layout.minimumWidth: 0; onTextEdited: root.chooseField("date"); Layout.fillWidth: true; placeholderText: "Year / date"; Accessible.name: "Year or date"; enabled: !root.busy }
            UI.TextField { id: trackField; visible: !root.bulk; Layout.minimumWidth: 0; Layout.preferredWidth: Units.dp(root.width < Units.dp(520) ? 96 : 120); placeholderText: "Track number"; Accessible.name: "Track number"; enabled: !root.busy }
        }
        UI.TextField { id: genreField; onTextEdited: root.chooseField("genre"); Layout.fillWidth: true; placeholderText: "Genre"; Accessible.name: "Genre"; enabled: !root.busy }
        Repeater {
            model: root.bulk ? ["artist", "album", "date", "genre"] : []
            delegate: RowLayout {
                required property string modelData
                UI.Switch { checked: root.selectedFields.includes(parent.modelData); enabled: !root.busy; onToggled: { const key = parent.modelData; root.selectedFields = checked ? root.selectedFields.concat([key]).filter((v,i,a) => a.indexOf(v) === i) : root.selectedFields.filter(v => v !== key); } }
                UI.TypeText { text: "Apply " + parent.modelData + " to every selected song"; typescale: Typography.body.small; color: UI.Theme.onSurface }
            }
        }
        UI.Button { text: "Find metadata online"; enabled: !root.busy; onClicked: root.run("search", {scope: root.scope, title: root.scope === "artist" ? artistField.text : root.scope === "album" ? albumField.text : titleField.text, artist: artistField.text}) }
        UI.TypeText { Layout.fillWidth: true; text: "Search sends the displayed title, album or artist name to MusicBrainz. Artwork is provided by Cover Art Archive; some releases have no cover."; wrapMode: Text.Wrap; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
        UI.LoadingIndicator { visible: root.busy; running: visible; Layout.alignment: Qt.AlignHCenter; Accessible.name: root.statusText }
        UI.TypeText { Layout.fillWidth: true; text: root.statusText; visible: !!text; wrapMode: Text.Wrap; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
        UI.Lists {
            Layout.fillWidth: true
            Repeater {
                model: root.matches
                delegate: UI.ListItem {
                    required property var modelData
                    text: modelData.title
                    supportingText: modelData.artist + " · " + modelData.album + (modelData.date ? " · " + modelData.date : "")
                    enabled: !root.busy
                    onClicked: {
                        if (!root.bulk) titleField.text = modelData.title;
                        artistField.text = modelData.artist;
                        if (root.bulk) root.chooseField("artist");
                        if (root.scope !== "artist") {
                            albumField.text = modelData.album; dateField.text = modelData.date;
                            if (root.bulk) { root.chooseField("album"); root.chooseField("date"); }
                        }
                        // Fetch cover only on an explicit action; a missing online cover does not block tag editing.
                        root.coverCandidate = modelData.coverUrl;
                        root.coverUrl = ""; root.previewArt = root.track?.art || ""; root.removeCover = false;
                        root.statusText = "Match selected. Review the fields, and optionally use its album art.";
                    }
                }
            }
        }
        UI.Button { visible: !!root.coverCandidate; text: "Use selected release's artwork"; enabled: !root.busy; onClicked: root.run("cover", {coverUrl: root.coverCandidate}) }
    }
    property string coverCandidate: ""
    onOpened: coverCandidate = ""
    Dialogs.FileDialog {
        id: artworkPicker
        title: "Choose album artwork"
        nameFilters: ["Images (*.jpg *.jpeg *.png *.webp)"]
        onAccepted: { root.coverUrl = selectedFile.toString(); root.previewArt = root.coverUrl; root.removeCover = false; }
    }
}
