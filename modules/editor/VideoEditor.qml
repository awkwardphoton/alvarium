pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Io
import Alvarium.Mpv 1.0 as Mpv
import "../.."
import "../../components" as UI

Scope {
    id: root

    property bool playing: false
    property string selectedClipId: ""
    property real pixelsPerSecond: Units.dp(42)
    property real timelineStart: 0
    property var clips: []
    property var undoStack: []
    property var redoStack: []
    readonly property bool hasMedia: media.source.toString().length > 0
    readonly property real mediaDuration: Math.max(1, media.duration)
    readonly property color stageSurface: UI.Theme.surfaceContainerLow

    function timeLabel(milliseconds) {
        const seconds = Math.max(0, Math.floor(milliseconds / 1000));
        const minutes = Math.floor(seconds / 60);
        return minutes + ":" + String(seconds % 60).padStart(2, "0");
    }
    function cloneClips() { return clips.map(clip => Object.assign({}, clip)); }
    function commit(next) {
        undoStack = undoStack.concat([cloneClips()]);
        redoStack = [];
        clips = next;
    }
    function undo() {
        if (!undoStack.length) return;
        redoStack = redoStack.concat([cloneClips()]);
        clips = undoStack[undoStack.length - 1];
        undoStack = undoStack.slice(0, -1);
    }
    function redo() {
        if (!redoStack.length) return;
        undoStack = undoStack.concat([cloneClips()]);
        clips = redoStack[redoStack.length - 1];
        redoStack = redoStack.slice(0, -1);
    }
    function importClip(source) {
        if (!source || source.toString().length === 0) return;
        media.source = source;
        media.pause();
        playing = false;
        const existing = clips.filter(clip => clip.kind === "video").length;
        const id = "clip-" + Date.now();
        const title = decodeURIComponent(source.toString().split("/").pop()).replace(/\.[^.]+$/, "");
        commit(clips.concat([{ id: id, kind: "video", title: title, offset: existing * 4,
            duration: Math.max(4, media.duration / 1000 || 12), color: UI.Theme.primaryContainer }]));
        selectedClipId = id;
    }
    function addTrack(kind) {
        const id = kind + "-" + Date.now();
        const labels = { audio: "Ambient audio", voice: "Voiceover", text: "Title" };
        commit(clips.concat([{ id: id, kind: kind, title: labels[kind], offset: Math.max(0, media.position / 1000),
            duration: 5, color: kind === "audio" ? UI.Theme.tertiaryContainer : UI.Theme.secondaryContainer }]));
        selectedClipId = id;
    }
    function splitSelected() {
        const index = clips.findIndex(clip => clip.id === selectedClipId);
        if (index < 0) return;
        const clip = clips[index];
        const at = Math.max(1, Math.min(clip.duration - 1, media.position / 1000 - clip.offset));
        if (clip.duration < 2 || at <= 0 || at >= clip.duration) return;
        const first = Object.assign({}, clip, { duration: at });
        const second = Object.assign({}, clip, { id: clip.id + "-split", offset: clip.offset + at, duration: clip.duration - at });
        const next = clips.slice(); next.splice(index, 1, first, second); commit(next); selectedClipId = second.id;
    }
    function removeSelected() {
        if (!selectedClipId) return;
        commit(clips.filter(clip => clip.id !== selectedClipId)); selectedClipId = "";
    }
    function setTimelinePosition(x) {
        const second = Math.max(0, (x + timelineView.contentX) / pixelsPerSecond + timelineStart);
        media.position = Math.min(mediaDuration, second * 1000);
    }
    function togglePlayback() {
        if (!hasMedia) { picker.open(); return; }
        if (media.playing) media.pause(); else media.play();
    }
    function updateClip(id, fields, commitChange) {
        const next = clips.map(clip => clip.id === id ? Object.assign({}, clip, fields) : clip);
        if (commitChange) commit(next); else clips = next;
    }

    Component.onCompleted: {
        ShellSettings.initialise();
        const source = Quickshell.env("ALVARIUM_EDITOR_SOURCE");
        if (source) importClip(source);
    }

    IpcHandler {
        target: "video-editor"
        function open(source: string): void { window.visible = true; window.requestActivate(); if (source) root.importClip(source); }
        function status(): string { return JSON.stringify({ source: media.source.toString(), playing: media.playing, clips: root.clips.length }); }
    }

    Controls.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(1280)
        height: Units.dp(800)
        minimumWidth: Units.dp(800)
        minimumHeight: Units.dp(560)
        title: root.hasMedia ? "" + decodeURIComponent(media.source.toString().split("/").pop()) + " — Alvarium Studio" : "Alvarium Studio"
        color: UI.Theme.surface
        onClosing: media.stop()

        Shortcut { sequence: "Ctrl+O"; onActivated: picker.open() }
        Shortcut { sequence: "Space"; onActivated: root.togglePlayback() }
        Shortcut { sequence: "Ctrl+Z"; onActivated: root.undo() }
        Shortcut { sequence: "Ctrl+Shift+Z"; onActivated: root.redo() }
        Shortcut { sequence: "Delete"; onActivated: root.removeSelected() }

        header: UI.AppBar {
            title: "Alvarium Studio"
            leadingIcon: "movie"
            leadingAccessibleName: "Alvarium Studio"
            actions: [{icon: "undo", name: "Undo"}, {icon: "redo", name: "Redo"}, {icon: "more_vert", name: "More options"}]
            onActionTriggered: index => {
                if (index === 0) root.undo();
                else if (index === 1) root.redo();
                else overflow.open();
            }
        }

        UI.Menu {
            id: overflow
            UI.MenuItem { text: "Import media"; leadingIcon: "add"; onTriggered: picker.open() }
            UI.MenuItem { text: "Export project"; leadingIcon: "ios_share"; onTriggered: toast.show("Export will be available with the render pipeline.") }
        }

        Item {
            anchors.fill: parent
            focus: true

            Rectangle {
                id: stage
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: timeline.top
                color: root.stageSurface

                Rectangle {
                    id: previewFrame
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Units.dp(80), (parent.height - Units.dp(120)) * 16 / 9)
                    height: Math.min(parent.height - Units.dp(120), (parent.width - Units.dp(80)) * 9 / 16)
                    radius: Units.md.sys.shape.corner.large
                    color: UI.Theme.shadow
                    clip: true
                    Mpv.MpvVideo { id: media; anchors.fill: parent; onPlayingChanged: root.playing = playing }
                    Rectangle { anchors.fill: parent; visible: !root.hasMedia; color: UI.Theme.surfaceContainerHighest }
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: !root.hasMedia
                        spacing: Units.dp(12)
                        UI.TypeText { text: "Start a new edit"; typescale: Typography.title.large; color: UI.Theme.onSurface; Layout.alignment: Qt.AlignHCenter }
                        UI.TypeText { text: "Import a video to add it to your timeline."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant; Layout.alignment: Qt.AlignHCenter }
                        UI.Button { text: "Import video"; symbol: "add"; Layout.alignment: Qt.AlignHCenter; onClicked: picker.open() }
                    }
                    UI.LoadingIndicator { anchors.centerIn: parent; visible: media.loading; running: visible }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Units.dp(18)
                    spacing: Units.dp(8)
                    UI.AppBarIconButton { symbol: "undo"; accessibleName: "Undo"; enabled: root.undoStack.length > 0; onClicked: root.undo() }
                    UI.AppBarIconButton { symbol: "redo"; accessibleName: "Redo"; enabled: root.redoStack.length > 0; onClicked: root.redo() }
                    UI.Button { text: root.playing ? "Pause" : "Play"; symbol: root.playing ? "pause" : "play_arrow"; size: UI.Button.Medium; onClicked: root.togglePlayback() }
                    UI.AppBarIconButton { symbol: "fullscreen"; accessibleName: "Fullscreen preview"; onClicked: window.showFullScreen() }
                }
            }

            Rectangle {
                id: timeline
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                height: Math.min(Units.dp(370), parent.height * 0.48)
                color: UI.Theme.surfaceContainer
                border.color: UI.Theme.outlineVariant
                border.width: Units.dp(1)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Units.dp(16)
                    spacing: Units.dp(12)
                    ColumnLayout {
                        Layout.preferredWidth: Units.dp(148)
                        Layout.fillHeight: true
                        spacing: Units.dp(8)
                        UI.TypeText { text: "Timeline"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
                        UI.TypeText { text: root.timeLabel(media.position) + " / " + root.timeLabel(media.duration); typescale: Typography.label.medium; color: UI.Theme.onSurfaceVariant }
                        Item { Layout.fillHeight: true }
                        UI.AppBarIconButton { symbol: "add"; accessibleName: "Import media"; onClicked: picker.open() }
                    }
                    Rectangle { Layout.fillHeight: true; Layout.preferredWidth: Units.dp(1); color: UI.Theme.outlineVariant }
                    Item {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true
                        Flickable {
                            id: timelineView
                            anchors.fill: parent
                            contentWidth: Math.max(width, (root.mediaDuration + 8) * root.pixelsPerSecond)
                            contentHeight: parent.height
                            boundsBehavior: Flickable.StopAtBounds
                            interactive: contentWidth > width
                            Item {
                                width: timelineView.contentWidth; height: timelineView.height
                                Repeater {
                                    model: Math.ceil(root.mediaDuration / 5) + 3
                                    delegate: Item {
                                        required property int index
                                        x: index * 5 * root.pixelsPerSecond; width: 5 * root.pixelsPerSecond; height: Units.dp(28)
                                        UI.MaterialIcon { visible: index > 0; anchors.left: parent.left; anchors.top: parent.top; icon: "more_vert"; iconSize: Units.dp(12); color: UI.Theme.outline }
                                        UI.TypeText { anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: Units.dp(4); text: root.timeLabel(index * 5000); typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                                        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: Units.dp(26); width: Units.dp(1); height: parent.parent.height - Units.dp(26); color: UI.Theme.outlineVariant }
                                    }
                                }
                                MouseArea { anchors.fill: parent; anchors.topMargin: Units.dp(28); onPressed: mouse => root.setTimelinePosition(mouse.x) }
                                Repeater {
                                    model: root.clips
                                    delegate: Rectangle {
                                        id: clipDelegate
                                        required property var modelData
                                        readonly property bool selected: root.selectedClipId === modelData.id
                                        x: modelData.offset * root.pixelsPerSecond
                                        y: modelData.kind === "video" ? Units.dp(42) : modelData.kind === "audio" ? Units.dp(112) : modelData.kind === "voice" ? Units.dp(182) : Units.dp(252)
                                        width: Math.max(Units.dp(72), modelData.duration * root.pixelsPerSecond)
                                        height: Units.dp(58)
                                        radius: Units.md.sys.shape.corner.medium
                                        color: modelData.color
                                        border.width: selected ? Units.dp(3) : Units.dp(1)
                                        border.color: selected ? UI.Theme.primary : UI.Theme.outlineVariant
                                        Behavior on x { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping } }
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: Units.dp(10)
                                            spacing: Units.dp(6)
                                            UI.MaterialIcon {
                                                icon: modelData.kind === "video" ? "movie" : modelData.kind === "audio" ? "music_note" : modelData.kind === "voice" ? "mic" : "title"
                                                iconSize: Units.dp(18)
                                                color: UI.Theme.onPrimaryContainer
                                            }
                                            UI.TypeText {
                                                Layout.fillWidth: true
                                                text: modelData.title
                                                elide: Text.ElideRight
                                                typescale: Typography.label.large
                                                color: UI.Theme.onPrimaryContainer
                                            }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; drag.target: clipDelegate; drag.axis: Drag.XAxis
                                            property real origin: 0
                                            onPressed: { origin = clipDelegate.x; root.selectedClipId = modelData.id }
                                            onReleased: { const offset = Math.max(0, Math.round(clipDelegate.x / root.pixelsPerSecond * 4) / 4); root.updateClip(modelData.id, {offset: offset}, true) }
                                        }
                                        Rectangle { width: Units.dp(6); height: parent.height - Units.dp(16); radius: width / 2; anchors.left: parent.left; anchors.leftMargin: Units.dp(4); anchors.verticalCenter: parent.verticalCenter; color: UI.Theme.onPrimaryContainer; opacity: 0.72 }
                                        Rectangle { width: Units.dp(6); height: parent.height - Units.dp(16); radius: width / 2; anchors.right: parent.right; anchors.rightMargin: Units.dp(4); anchors.verticalCenter: parent.verticalCenter; color: UI.Theme.onPrimaryContainer; opacity: 0.72 }
                                    }
                                }
                                Rectangle {
                                    x: media.position / 1000 * root.pixelsPerSecond - width / 2; y: 0; width: Units.dp(2); height: parent.height
                                    color: UI.Theme.primary; z: 4
                                    Rectangle { width: Units.dp(56); height: Units.dp(30); radius: height / 2; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top; color: UI.Theme.primaryContainer; UI.TypeText { anchors.centerIn: parent; text: root.timeLabel(media.position); typescale: Typography.label.medium; color: UI.Theme.onPrimaryContainer } }
                                }
                            }
                        }
                        UI.ScrollBar {
                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                            orientation: "horizontal"; flickable: timelineView; visibility: "interact"; style: "standard"
                        }
                    }
                }
                Row {
                    anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.leftMargin: Units.dp(28); anchors.bottomMargin: Units.dp(14); spacing: Units.dp(8)
                    UI.AppBarIconButton { symbol: "content_cut"; accessibleName: "Split selected clip"; enabled: !!root.selectedClipId; onClicked: root.splitSelected() }
                    UI.AppBarIconButton { symbol: "audiotrack"; accessibleName: "Add audio track"; onClicked: root.addTrack("audio") }
                    UI.AppBarIconButton { symbol: "mic"; accessibleName: "Add voiceover track"; onClicked: root.addTrack("voice") }
                    UI.AppBarIconButton { symbol: "title"; accessibleName: "Add title"; onClicked: root.addTrack("text") }
                    UI.AppBarIconButton { symbol: "delete"; accessibleName: "Delete selected clip"; enabled: !!root.selectedClipId; onClicked: root.removeSelected() }
                }
                UI.ExtendedFab { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.rightMargin: Units.dp(24); anchors.bottomMargin: Units.dp(12); text: "Export"; symbol: "ios_share"; onClicked: toast.show("Export will be available with the render pipeline.") }
            }
        }

        Dialogs.FileDialog {
            id: picker
            title: "Import video"
            nameFilters: ["Video files (*.mp4 *.mkv *.webm *.mov *.avi *.m4v *.mpeg *.mpg)", "All files (*)"]
            onAccepted: root.importClip(selectedFile)
        }
        UI.Snackbar { id: toast }
    }
}
