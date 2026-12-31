pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import Alvarium.Mpv 1.0 as Mpv
import Quickshell
import Quickshell.Io
import "../.."
import "../../components" as UI

Scope {
    id: root
    property bool controlsVisible: true
    property bool loopTrack: false
    property bool stopped: false
    property string artwork: ""
    property string artworkSource: ""
    // Set by openRequest for streams (e.g. Jellyfin) whose URL is no useful name.
    property string remoteTitle: ""
    readonly property string displayTitle: remoteTitle || (hasSource ? decodeURIComponent(mediaUrl.split("/").pop()) : "")
    readonly property string mediaUrl: media.source.toString()
    onMediaUrlChanged: { artwork = ""; artworkDelay.restart(); }
    readonly property bool hasSource: media.source.toString().length > 0
    readonly property bool playing: media.playing
    readonly property color controlForeground: Colors.darkOnSurface
    readonly property color controlSurface: Colors.darkSurfaceContainerHigh
    readonly property var subtitleTracks: media.tracks.filter(track => track.type === "sub")
    readonly property var audioTracks: media.tracks.filter(track => track.type === "audio")
    readonly property var subtitleSizes: [
        {name: "Label medium", token: Typography.label.medium},
        {name: "Body medium", token: Typography.body.medium},
        {name: "Title medium", token: Typography.title.medium},
        {name: "Headline medium", token: Typography.headline.medium},
        {name: "Display medium", token: Typography.display.medium}
    ]
    property int subtitleSizeIndex: 3
    readonly property color subtitleTextColor: Colors.lightSurfaceBright
    readonly property color subtitleOutlineColor: Colors.lightOnSurface
    onSubtitleTextColorChanged: Qt.callLater(updateSubtitleColors)
    onSubtitleOutlineColorChanged: Qt.callLater(updateSubtitleColors)
    readonly property real subtitleFontSize: subtitleFontInfo.pixelSize * 720 / Math.max(1, window.height)
    onSubtitleFontSizeChanged: Qt.callLater(updateSubtitleSize)
    FontInfo {
        id: subtitleFontInfo
        font: root.subtitleSizes[root.subtitleSizeIndex].token.font
    }
    readonly property real subtitleBottomMargin: Units.dp(64)
        + controls.opacity * (controls.height + controls.anchors.bottomMargin)
    // mpv measures text margins against a 720-high reference canvas.
    readonly property int textMarginY: Math.round(subtitleBottomMargin * 720 / Math.max(1, window.height))
    onTextMarginYChanged: Qt.callLater(updateSubtitlePosition)
    onPlayingChanged: { if (playing) stopped = false; revealControls(); }
    Component.onCompleted: {
        ShellSettings.initialise();
        const source = Quickshell.env("ALVARIUM_VIDEO_SOURCE");
        if (source) {
            openSource(source);
            // Session recovery can restore an idle player without starting audio.
            if (Quickshell.env("ALVARIUM_VIDEO_START_PAUSED") === "1") media.pause();
        }
        Qt.callLater(updateSubtitlePosition);
        Qt.callLater(updateSubtitleSize);
        Qt.callLater(updateSubtitleColors);
    }

    function mpvColor(color) {
        // mpv accepts #AARRGGBB; preserve the theme token's alpha as well.
        return "#" + [color.a, color.r, color.g, color.b]
            .map(channel => Math.round(channel * 255).toString(16).padStart(2, "0")).join("");
    }
    function updateSubtitleColors() {
        media.command(["set", "sub-color", mpvColor(subtitleTextColor)]);
        media.command(["set", "sub-outline-color", mpvColor(subtitleOutlineColor)]);
    }

    function updateSubtitleSize() {
        // Cancel mpv's window-relative scaling so the selected typescale size
        // matches Qt text, including when the player is resized or fullscreen.
        media.command(["set", "sub-font-size", subtitleFontSize]);
    }
    function mediaTag(name) {
        const tags = media.metadata;
        const key = Object.keys(tags).find(key => key.toLowerCase() === name);
        return key ? String(tags[key]) : "";
    }
    function loadArtwork() {
        if (!mediaUrl || artworkQuery.running) return;
        artworkSource = mediaUrl;
        artworkQuery.command = [Qt.resolvedUrl("../../scripts/media-artwork").toString().replace("file://", ""), mediaUrl];
        artworkQuery.running = true;
    }
    Timer { id: artworkDelay; interval: Motion.durationShort3; onTriggered: root.loadArtwork() }
    Process {
        id: artworkQuery
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.artworkSource !== root.mediaUrl) return;
                try { root.artwork = JSON.parse(text).artUrl || ""; } catch (error) { root.artwork = ""; }
            }
        }
        onExited: if (root.artworkSource !== root.mediaUrl) artworkDelay.restart()
    }
    MprisService {
        serviceName: "AlvariumVideo"
        identity: "Alvarium Player"
        desktopEntry: "org.alvarium.Player"
        state: ({
            url: root.mediaUrl,
            title: root.remoteTitle || root.mediaTag("title") || media.mediaTitle || root.displayTitle,
            artist: root.mediaTag("artist"), album: root.mediaTag("album"), artUrl: root.artwork,
            duration: media.duration, position: media.position,
            playbackStatus: !root.hasSource || root.stopped || media.ended || media.errorString.length > 0 ? "Stopped" : root.playing ? "Playing" : "Paused",
            volume: media.muted ? 0 : media.volume, rate: media.speed,
            shuffle: false, loopStatus: root.loopTrack ? "Track" : "None", supportsQueue: false,
            CanGoNext: false, CanGoPrevious: false, CanPlay: root.hasSource && media.errorString.length === 0, CanPause: media.hasAudio || media.hasVideo,
            CanSeek: media.seekable, uriSchemes: ["file", "http", "https"],
            mimeTypes: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo", "video/mpeg", "video/ogg"]
        })
        onCommand: (name, value) => {
            if (name === "Raise") { window.visible = true; window.requestActivate(); }
            else if (name === "PlayPause") root.togglePlayback();
            else if (name === "Play") media.play();
            else if (name === "Pause") media.pause();
            else if (name === "Stop") { media.pause(); media.position = 0; root.stopped = true; }
            else if (name === "Seek") media.position = Math.max(0, Math.min(media.duration, media.position + value));
            else if (name === "SetPosition") media.position = value;
            else if (name === "SetVolume") { media.muted = false; media.volume = value; }
            else if (name === "SetRate") media.speed = value;
            else if (name === "SetLoopStatus") root.loopTrack = value === "Track";
            else if (name === "OpenUri") root.openSource(value);
        }
    }

    function updateSubtitlePosition() {
        media.command(["set", "sub-pos", 100]);
        media.command(["set", "sub-margin-y", textMarginY]);
        media.command(["set", "osd-margin-y", textMarginY]);
    }

    // options: {title, startMs, headers: ["Name: value", ...]}. Headers and the
    // start position are reset on every open so they never leak to the next file.
    function openSource(source, options) {
        if (!source || source.toString().length === 0) return;
        const settings = options || {};
        remoteTitle = settings.title || "";
        media.command(["set", "start", settings.startMs > 0 ? String(settings.startMs / 1000) : "none"]);
        // Appending one by one keeps commas inside a header value intact.
        media.command(["change-list", "http-header-fields", "clr", ""]);
        for (const header of settings.headers || []) media.command(["change-list", "http-header-fields", "append", header]);
        media.command(["set", "force-media-title", remoteTitle]);
        media.stop();
        media.source = source;
        window.visible = true;
        media.play();
        revealControls();
    }
    function togglePlayback() {
        if (!hasSource) { filePicker.open(); return; }
        if (playing) media.pause();
        else {
            if (media.ended) media.position = 0;
            media.play();
        }
        revealControls();
    }
    function seekBy(milliseconds) {
        if (media.seekable) media.position = Math.max(0, Math.min(media.duration, media.position + milliseconds));
        revealControls();
    }
    function toggleFullscreen() {
        if (window.visibility === Window.FullScreen) window.showNormal();
        else window.showFullScreen();
        revealControls();
    }
    function revealControls() { controlsVisible = true; controlsTimeout.restart(); }
    function timeLabel(milliseconds) {
        const seconds = Math.max(0, Math.floor(milliseconds / 1000));
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds / 60) % 60;
        return (hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") : minutes)
            + ":" + String(seconds % 60).padStart(2, "0");
    }

    component PlayerButton: UI.AppBarIconButton {
        iconColor: root.controlForeground
    }
    component ControlPill: Rectangle {
        id: pill
        default property alias content: pillLayout.data
        implicitWidth: pillLayout.implicitWidth + Units.dp(8)
        implicitHeight: Units.dp(56)
        radius: Units.md.sys.shape.corner.large
        color: Qt.rgba(root.controlSurface.r, root.controlSurface.g, root.controlSurface.b, 0.75)
        RowLayout { id: pillLayout; anchors.fill: parent; anchors.margins: Units.dp(4); spacing: 0 }
    }
    IpcHandler {
        target: "video-player"
        function open(source: string): void {
            window.visible = true;
            window.requestActivate();
            if (source.length > 0) root.openSource(source);
        }
        // Opens a JSON request file {url, title, startMs, headers} and deletes it.
        // Callers pass credentials this way so they stay out of argv and URLs.
        function openRequest(path: string): void {
            window.visible = true;
            window.requestActivate();
            requestFile.path = "";
            requestFile.path = path;
        }
        function pause(): void { media.pause(); root.revealControls(); }
        function play(): void { media.play(); }
        function seek(milliseconds: int): void { if (media.seekable) media.position = milliseconds; }
        function speed(rate: string): void { media.speed = Number(rate); }
        function subtitle(id: int): void { media.command(["set", "sid", id]); media.subtitleVisible = true; }
        function subtitleSize(index: int): void {
            if (index >= 0 && index < root.subtitleSizes.length) root.subtitleSizeIndex = index;
        }
        function capture(path: string): void { playerContent.grabToImage(result => result.saveToFile(path)); }
        function status(): string {
            return JSON.stringify({backend: "libmpv", source: media.source.toString(), title: root.remoteTitle, ended: media.ended, duration: media.duration,
                position: media.position, playing: root.playing, seekable: media.seekable,
                hasVideo: media.hasVideo, hasAudio: media.hasAudio, speed: media.speed,
                subtitleVisible: media.subtitleVisible, tracks: media.tracks, error: media.errorString,
                controlsOpacity: controls.opacity, subtitleBottomMargin: root.subtitleBottomMargin,
                textMarginY: root.textMarginY, subtitleSize: root.subtitleSizes[root.subtitleSizeIndex].name,
                subtitleFontPixels: subtitleFontInfo.pixelSize});
        }
    }
    FileView {
        id: requestFile
        onLoaded: {
            const request = (() => { try { return JSON.parse(text()); } catch (error) { return null; } })();
            requestCleanup.command = ["rm", "-f", "--", path];
            requestCleanup.running = true;
            if (request && request.url) root.openSource(request.url, request);
        }
    }
    Process { id: requestCleanup }
    Timer {
        id: controlsTimeout
        interval: Motion.durationExtraLong4 * 3
        onTriggered: {
            if (!root.playing) { root.controlsVisible = true; return; }
            if (controlHover.hovered || seekBar.seekingDrag || volumeControl.pressed || settingsPopup.visible || subtitlePopup.visible || speedPopup.visible) restart();
            else root.controlsVisible = false;
        }
    }

    Controls.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(960)
        height: Units.dp(540)
        minimumWidth: Units.dp(400)
        minimumHeight: Units.dp(240)
        title: root.hasSource ? root.displayTitle + " — Alvarium Player" : "Alvarium Player"
        color: UI.Theme.shadow
        onClosing: media.stop()

        Shortcut { sequence: "Space"; enabled: !filePicker.visible; onActivated: root.togglePlayback() }
        Shortcut { sequence: "Left"; enabled: !filePicker.visible; onActivated: root.seekBy(-5000) }
        Shortcut { sequence: "Right"; enabled: !filePicker.visible; onActivated: root.seekBy(5000) }
        Shortcut { sequence: "Ctrl+O"; onActivated: filePicker.open() }
        Shortcut { sequence: "F"; enabled: !filePicker.visible; onActivated: root.toggleFullscreen() }
        Shortcut { sequence: "M"; enabled: !filePicker.visible; onActivated: { media.muted = !media.muted; root.revealControls(); } }
        Shortcut { sequence: "Escape"; enabled: window.visibility === Window.FullScreen && !filePicker.visible; onActivated: window.showNormal() }

        Item {
            id: playerContent
            anchors.fill: parent
            Mpv.MpvVideo {
                id: media
                anchors.fill: parent
                onEndedChanged: if (ended && root.loopTrack) play()
            }
            Rectangle {
                anchors.fill: parent
                visible: !root.hasSource || media.errorString.length > 0
                color: UI.Theme.surface
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.controlsVisible ? Qt.ArrowCursor : Qt.BlankCursor
                onPositionChanged: root.revealControls()
                onClicked: root.revealControls()
                onDoubleClicked: root.toggleFullscreen()
            }
            DropArea {
                anchors.fill: parent
                onDropped: drop => {
                    if (drop.hasUrls && drop.urls.length > 0) {
                        root.openSource(drop.urls[0]);
                        drop.acceptProposedAction();
                    }
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - Units.dp(48), Units.dp(480))
                visible: !root.hasSource || media.errorString.length > 0
                spacing: Spacing.space200
                UI.TypeText {
                    Layout.fillWidth: true
                    text: media.errorString.length > 0 ? "Could not play this video" : "Open a video"
                    typescale: Typography.title.large
                    color: UI.Theme.onSurface
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    text: media.errorString.length > 0 ? media.errorString : "Drop a video here or choose a file."
                    typescale: Typography.body.medium
                    color: UI.Theme.onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
                UI.Button { Layout.alignment: Qt.AlignHCenter; text: "Choose video"; prominent: true; onClicked: filePicker.open() }
            }
            UI.LoadingIndicator {
                anchors.centerIn: parent
                visible: media.loading
                running: visible
            }
            Item {
                id: controls
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Units.dp(20)
                implicitHeight: controlLayout.implicitHeight
                opacity: root.controlsVisible || !root.playing ? 1 : 0
                enabled: opacity > 0.01
                HoverHandler { id: controlHover }
                Behavior on opacity {
                    enabled: !Motion.reducedMotion
                    NumberAnimation {
                        duration: Motion.duration(root.controlsVisible ? Motion.durationShort3 : Motion.durationShort2)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root.controlsVisible ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
                    }
                }
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: -Units.dp(20)
                    anchors.rightMargin: -Units.dp(20)
                    anchors.bottomMargin: -Units.dp(20)
                    height: Math.min(playerContent.height * 0.5, Units.dp(280))
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(UI.Theme.shadow.r, UI.Theme.shadow.g, UI.Theme.shadow.b, 0) }
                        GradientStop { position: 1; color: Qt.rgba(UI.Theme.shadow.r, UI.Theme.shadow.g, UI.Theme.shadow.b, 0.65) }
                    }
                }
                ColumnLayout {
                    id: controlLayout
                    anchors.fill: parent
                    spacing: Spacing.space100
                    UI.Progress {
                        id: seekBar
                        Layout.fillWidth: true
                        Layout.preferredHeight: Units.dp(32)
                        seek: true
                        stop: false
                        thumbWidth: Units.dp(4)
                        thumbHeight: Units.dp(24)
                        progressColor: root.controlForeground
                        thumbColor: root.controlForeground
                        trackColor: Qt.rgba(root.controlForeground.r, root.controlForeground.g, root.controlForeground.b, 0.38)
                        from: 0
                        to: Math.max(1, media.duration)
                        value: media.position
                        enabled: media.seekable
                        Accessible.name: "Playback position"
                        onSeekRequested: requestedValue => { media.position = Math.round(requestedValue); root.revealControls(); }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Spacing.space100
                        ControlPill {
                            PlayerButton {
                                Layout.preferredWidth: Units.dp(window.width >= Units.dp(640) ? 80 : 48)
                                symbol: root.playing ? "pause" : "play_arrow"
                                accessibleName: root.playing ? "Pause" : "Play"
                                onClicked: root.togglePlayback()
                            }
                        }
                        ControlPill {
                            PlayerButton { visible: window.width >= Units.dp(640); symbol: "replay_10"; accessibleName: "Back ten seconds"; enabled: media.seekable; onClicked: root.seekBy(-10000) }
                            PlayerButton { visible: window.width >= Units.dp(640); symbol: "forward_10"; accessibleName: "Forward ten seconds"; enabled: media.seekable; onClicked: root.seekBy(10000) }
                            UI.TypeText {
                                Layout.leftMargin: Units.dp(8)
                                Layout.rightMargin: Units.dp(12)
                                text: root.timeLabel(media.position) + " / " + root.timeLabel(media.duration)
                                typescale: Typography.label.medium
                                color: root.controlForeground
                            }
                        }
                        Item { Layout.fillWidth: true }
                        ControlPill {
                            PlayerButton {
                                symbol: media.muted || media.volume === 0 ? "volume_off" : "volume_up"
                                accessibleName: "Volume"
                                onClicked: settingsPopup.open()
                            }
                            PlayerButton { visible: window.width >= Units.dp(640); symbol: "closed_caption"; accessibleName: "Subtitles"; onClicked: subtitlePopup.open() }
                            Controls.Button {
                                visible: window.width >= Units.dp(640)
                                implicitWidth: Units.dp(48); implicitHeight: Units.dp(48)
                                Accessible.name: "Playback speed"
                                onClicked: speedPopup.open()
                                background: Rectangle { radius: width / 2; color: root.controlForeground; opacity: parent.hovered ? StateLayer.hovered : 0 }
                                contentItem: UI.TypeText { text: media.speed + "×"; typescale: Typography.label.large; color: root.controlForeground; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                            }
                            PlayerButton { symbol: "settings"; accessibleName: "Player settings"; onClicked: settingsPopup.open() }
                            PlayerButton {
                                symbol: window.visibility === Window.FullScreen ? "fullscreen_exit" : "fullscreen"
                                accessibleName: window.visibility === Window.FullScreen ? "Exit fullscreen" : "Fullscreen"
                                onClicked: root.toggleFullscreen()
                            }
                        }
                    }
                }
            }
        }
        Controls.Popup {
            id: settingsPopup
            x: Math.max(Units.dp(12), window.width - width - Units.dp(20))
            y: Math.max(Units.dp(12), window.height - controls.height - height - Units.dp(32))
            width: Math.min(Units.dp(320), window.width - Units.dp(24))
            padding: Spacing.space200
            background: Rectangle { radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerHigh }
            contentItem: ColumnLayout {
                spacing: Units.dp(12)
                UI.TypeText { text: "Player settings"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
                RowLayout {
                    UI.AppBarIconButton { symbol: media.muted ? "volume_off" : "volume_up"; accessibleName: media.muted ? "Unmute" : "Mute"; onClicked: media.muted = !media.muted }
                    UI.Sliders { id: volumeControl; Layout.fillWidth: true; size: UI.Sliders.ExtraSmall; from: 0; to: 1; value: media.volume; Accessible.name: "Volume"; onMoved: { media.volume = value; media.muted = false; } }
                }
                UI.Button { text: "Playback speed · " + media.speed + "×"; onClicked: { settingsPopup.close(); speedPopup.open(); } }
                UI.Button { text: "Subtitles"; onClicked: { settingsPopup.close(); subtitlePopup.open(); } }
                UI.TypeText { text: "Subtitle size"; typescale: Typography.label.large; color: UI.Theme.onSurface }
                UI.ComboBox {
                    Layout.fillWidth: true
                    Accessible.name: "Subtitle size"
                    model: root.subtitleSizes.map(size => size.name + " · " + size.token.pointSize + "sp")
                    currentIndex: root.subtitleSizeIndex
                    onActivated: root.subtitleSizeIndex = currentIndex
                }
                UI.TypeText { visible: root.audioTracks.length > 1; text: "Audio track"; typescale: Typography.label.large; color: UI.Theme.onSurface }
                UI.ComboBox {
                    visible: root.audioTracks.length > 1
                    Layout.fillWidth: true
                    model: root.audioTracks.map(track => track.title || track.lang || "Track " + track.id)
                    onActivated: media.command(["set", "aid", root.audioTracks[currentIndex].id])
                }
                UI.Button { text: "Open video"; onClicked: { settingsPopup.close(); filePicker.open(); } }
            }
        }
        Controls.ButtonGroup { id: speedChoices }
        Controls.ButtonGroup { id: subtitleChoices }
        UI.Menu {
            id: speedPopup
            x: Math.max(Units.dp(12), window.width - width - Units.dp(20))
            y: Math.max(Units.dp(12), window.height - controls.height - height - Units.dp(32))
            width: Units.dp(220)
            Instantiator {
                model: [0.5, 0.75, 1, 1.25, 1.5, 2]
                delegate: UI.MenuItem {
                    required property real modelData
                    Controls.ButtonGroup.group: speedChoices
                    text: modelData + "×"; leadingIcon: "speed"
                    checkable: true; checked: Math.abs(media.speed - modelData) < 0.001
                    onTriggered: media.speed = modelData
                }
                onObjectAdded: (index, object) => speedPopup.insertItem(index, object)
                onObjectRemoved: (index, object) => speedPopup.removeItem(object)
            }
        }
        UI.Menu {
            id: subtitlePopup
            x: Math.max(Units.dp(12), window.width - width - Units.dp(20))
            y: Math.max(Units.dp(12), window.height - controls.height - height - Units.dp(32))
            width: Math.min(Units.dp(320), window.width - Units.dp(24))
            UI.MenuItem {
                Controls.ButtonGroup.group: subtitleChoices
                text: "Subtitles off"; leadingIcon: "closed_caption_off"; checkable: true
                checked: !media.subtitleVisible || !root.subtitleTracks.some(track => track.selected)
                onTriggered: media.subtitleVisible = false
            }
            Instantiator {
                model: root.subtitleTracks
                delegate: UI.MenuItem {
                    required property var modelData
                    Controls.ButtonGroup.group: subtitleChoices
                    text: modelData.title || modelData.lang || "Subtitle " + modelData.id
                    leadingIcon: "closed_caption"; checkable: true
                    checked: media.subtitleVisible && modelData.selected
                    onTriggered: { media.command(["set", "sid", modelData.id]); media.subtitleVisible = true; }
                }
                onObjectAdded: (index, object) => subtitlePopup.insertItem(index + 1, object)
                onObjectRemoved: (index, object) => subtitlePopup.removeItem(object)
            }
            UI.MenuItem { visible: root.subtitleTracks.length === 0; text: "No subtitle tracks"; enabled: false }
        }
        Dialogs.FileDialog {
            id: filePicker
            title: "Open video"
            nameFilters: ["Video files (*.mp4 *.mkv *.webm *.mov *.avi *.m4v *.ogv *.mpeg *.mpg)", "All files (*)"]
            onAccepted: root.openSource(selectedFile)
        }
    }
}
