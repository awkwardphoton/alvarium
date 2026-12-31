pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Window
import Alvarium.Mpv 1.0 as Mpv
import "../.."
import "../../components" as UI

// Plays a Jellyfin stream inside the client's own window, on the same mpv
// component Alvarium Player uses. Works with a mouse or with the arrow keys from
// the sofa: Left/Right seek, Enter pauses, Down reaches the buttons, Back closes.
FocusScope {
    id: root
    // The window this is drawn in, for full screen. Set by the client.
    property var window: null
    readonly property alias media: media
    readonly property bool open: media.source.toString().length > 0
    readonly property bool playing: media.playing
    property string title: ""
    property string subtitle: ""
    property bool controlsVisible: true
    // "seek" (Left/Right seek) or "buttons" (Left/Right pick a button).
    property string zone: "seek"
    property int button: 0
    // Full screen asked for by the player, undone when it closes.
    property bool madeFullScreen: false
    // positionMs is -1 when the video never loaded, so nothing should be reported.
    signal closed(int positionMs, bool ended)
    // Counts as watched only near the end, like Jellyfin's own 90% rule; a
    // stream that stops early (or a stall that hits end-of-file) doesn't.
    // The last position mpv really reached, -1 until it has; a read of 0:00
    // while the resume seek is still landing doesn't count.
    property real reached: -1
    readonly property real livePosition: media.duration > 0 && !media.loading && media.position > 0 ? media.position : -1
    onLivePositionChanged: if (livePosition >= 0) reached = livePosition
    readonly property bool nearEnd: media.duration > 0 && media.position >= media.duration * 0.9

    readonly property color foreground: Colors.darkOnSurface
    readonly property color surface: Colors.darkSurfaceContainerHigh
    readonly property var subtitleTracks: media.tracks.filter(track => track.type === "sub")
    readonly property var audioTracks: media.tracks.filter(track => track.type === "audio")
    readonly property bool fullScreen: !!window && window.visibility === Window.FullScreen

    // options: {title, subtitle, startMs, headers: ["Name: value", ...]}
    function start(source, options) {
        const settings = options || {};
        title = settings.title || "";
        reached = -1;
        subtitle = settings.subtitle || "";
        media.command(["set", "start", settings.startMs > 0 ? String(settings.startMs / 1000) : "none"]);
        // One by one, so commas inside a header value stay intact.
        media.command(["change-list", "http-header-fields", "clr", ""]);
        for (const header of settings.headers || []) media.command(["change-list", "http-header-fields", "append", header]);
        media.command(["set", "force-media-title", title]);
        media.stop();
        media.source = source;
        media.play();
        zone = "seek";
        madeFullScreen = false;
        forceActiveFocus();
        revealControls();
    }
    function close(ended) {
        if (!open) return;
        const finished = ended === true && nearEnd;
        const position = finished ? media.duration : Math.round(reached);
        media.stop();
        media.source = "";
        subtitleMenu.close();
        audioMenu.close();
        if (madeFullScreen && fullScreen) window.showNormal();
        madeFullScreen = false;
        root.closed(position, finished);
    }
    function togglePlayback() {
        if (media.playing) media.pause();
        else media.play();
        revealControls();
    }
    function seekBy(milliseconds) {
        if (media.seekable) media.position = Math.max(0, Math.min(media.duration, media.position + milliseconds));
        revealControls();
    }
    function toggleFullScreen() {
        if (fullScreen) { window.showNormal(); madeFullScreen = false; }
        else { window.showFullScreen(); madeFullScreen = true; }
        revealControls();
    }
    function revealControls() { controlsVisible = true; hideTimer.restart(); }
    function timeLabel(milliseconds) {
        const seconds = Math.max(0, Math.floor(milliseconds / 1000));
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds / 60) % 60;
        return (hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") : minutes) + ":" + String(seconds % 60).padStart(2, "0");
    }
    function showMenu(menu, anchor) {
        hideTimer.stop();
        menu.popup(anchor, 0, -menu.implicitHeight - Units.dp(8));
    }

    // The buttons, in order, for the arrow keys.
    readonly property var buttons: [playButton, backButton, forwardButton, subtitleButton, audioButton, fullScreenButton, closeButton].filter(item => item.visible)
    function activateButton() {
        const target = buttons[Math.min(button, buttons.length - 1)];
        if (target) target.clicked();
    }

    Timer {
        id: hideTimer
        interval: 3500
        onTriggered: {
            if (mouseArea.containsMouse && controlHover.hovered || seekBar.seekingDrag || subtitleMenu.visible || audioMenu.visible) restart();
            else if (media.playing) { root.controlsVisible = false; root.zone = "seek"; }
        }
    }

    Keys.onPressed: event => {
        const key = event.key;
        if ([Qt.Key_Escape, Qt.Key_Back, Qt.Key_Backspace, Qt.Key_MediaStop].includes(key)) {
            if (zone === "buttons") { zone = "seek"; revealControls(); }
            else root.close(false);
        } else if ([Qt.Key_MediaPlay, Qt.Key_MediaPause, Qt.Key_MediaTogglePlayPause, Qt.Key_K].includes(key)) {
            togglePlayback();
        } else if (key === Qt.Key_F) {
            toggleFullScreen();
        } else if (key === Qt.Key_M) {
            media.muted = !media.muted;
            revealControls();
        } else if (zone === "buttons") {
            if (key === Qt.Key_Left) button = Math.max(0, button - 1);
            else if (key === Qt.Key_Right) button = Math.min(buttons.length - 1, button + 1);
            else if (key === Qt.Key_Up) zone = "seek";
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(key)) activateButton();
            else return;
            revealControls();
        } else {
            if (key === Qt.Key_Left) seekBy(-10000);
            else if (key === Qt.Key_Right) seekBy(30000);
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(key)) togglePlayback();
            else if (key === Qt.Key_Down) { if (controlsVisible) { zone = "buttons"; button = 0; } revealControls(); }
            else if (key === Qt.Key_Up) revealControls();
            else return;
        }
        event.accepted = true;
    }

    Rectangle { anchors.fill: parent; color: "black" }
    Mpv.MpvVideo {
        id: media
        objectName: "jellyfinVideo"
        anchors.fill: parent
        // At the real end, close; if the stream stopped early, stay so it can be resumed.
        onEndedChanged: if (ended && root.open) { if (root.nearEnd) Qt.callLater(() => root.close(true)); else root.revealControls(); }
    }
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.controlsVisible ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: root.revealControls()
        onClicked: root.controlsVisible ? root.togglePlayback() : root.revealControls()
        onDoubleClicked: root.toggleFullScreen()
    }
    UI.LoadingIndicator {
        anchors.centerIn: parent
        visible: media.loading && media.errorString.length === 0
        running: visible
    }
    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - Units.dp(48), Units.dp(520))
        visible: media.errorString.length > 0
        spacing: Spacing.space200
        UI.TypeText { Layout.fillWidth: true; text: "Could not play this video"; typescale: Typography.title.large; color: root.foreground; horizontalAlignment: Text.AlignHCenter }
        UI.TypeText { Layout.fillWidth: true; text: media.errorString; typescale: Typography.body.medium; color: root.foreground; opacity: 0.8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
        UI.Button { Layout.alignment: Qt.AlignHCenter; text: "Close"; prominent: true; onClicked: root.close(false) }
    }

    // ---- Title across the top ----
    Item {
        id: header
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Units.dp(140)
        opacity: root.controlsVisible || !media.playing ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(root.controlsVisible ? Motion.durationShort3 : Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: root.controlsVisible ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.6) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0) }
            }
        }
        RowLayout {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Spacing.space300 }
            spacing: Spacing.space200
            UI.AppBarIconButton { symbol: "arrow_back"; accessibleName: "Back"; iconColor: root.foreground; focusPolicy: Qt.NoFocus; onClicked: root.close(false) }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                UI.TypeText { Layout.fillWidth: true; text: root.title; typescale: Typography.title.large; color: root.foreground; elide: Text.ElideRight }
                UI.TypeText { Layout.fillWidth: true; visible: text.length > 0; text: root.subtitle; typescale: Typography.body.medium; color: root.foreground; opacity: 0.8; elide: Text.ElideRight }
            }
        }
    }

    // ---- Seek bar and buttons along the bottom ----
    Item {
        id: controls
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Spacing.space400 }
        implicitHeight: controlLayout.implicitHeight
        opacity: root.controlsVisible || !media.playing ? 1 : 0
        visible: opacity > 0.01
        HoverHandler { id: controlHover }
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(root.controlsVisible ? Motion.durationShort3 : Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: root.controlsVisible ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: -Spacing.space400; rightMargin: -Spacing.space400; bottomMargin: -Spacing.space400 }
            height: Math.min(root.height * 0.5, Units.dp(300))
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.7) }
            }
        }
        ColumnLayout {
            id: controlLayout
            anchors.fill: parent
            spacing: Spacing.space150
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.space200
                UI.TypeText { text: root.timeLabel(media.position); typescale: Typography.label.large; color: root.foreground }
                Item { Layout.fillWidth: true }
                UI.TypeText { text: "−" + root.timeLabel(Math.max(0, media.duration - media.position)); typescale: Typography.label.large; color: root.foreground }
            }
            UI.Progress {
                id: seekBar
                objectName: "jellyfinSeekBar"
                Layout.fillWidth: true
                Layout.preferredHeight: Units.dp(32)
                seek: true
                stop: false
                thumbWidth: Units.dp(4)
                thumbHeight: Units.dp(root.zone === "seek" && root.activeFocus ? 28 : 20)
                progressColor: root.zone === "seek" && root.activeFocus ? UI.Theme.primary : root.foreground
                thumbColor: progressColor
                trackColor: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.38)
                from: 0
                to: Math.max(1, media.duration)
                value: media.position
                enabled: media.seekable
                Accessible.name: "Playback position"
                onSeekRequested: requestedValue => { media.position = Math.round(requestedValue); root.forceActiveFocus(); root.revealControls(); }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.space100
                PlayerButton { player: root; id: playButton; objectName: "jellyfinPlayButton"; symbol: media.playing ? "pause" : "play_arrow"; accessibleName: media.playing ? "Pause" : "Play"; onClicked: root.togglePlayback() }
                PlayerButton { player: root; id: backButton; symbol: "replay_10"; accessibleName: "Back ten seconds"; enabled: media.seekable; onClicked: root.seekBy(-10000) }
                PlayerButton { player: root; id: forwardButton; symbol: "forward_30"; accessibleName: "Forward thirty seconds"; enabled: media.seekable; onClicked: root.seekBy(30000) }
                Item { Layout.fillWidth: true }
                PlayerButton { player: root; id: subtitleButton; symbol: "closed_caption"; accessibleName: "Subtitles"; visible: root.subtitleTracks.length > 0; onClicked: root.showMenu(subtitleMenu, subtitleButton) }
                PlayerButton { player: root; id: audioButton; symbol: "audiotrack"; accessibleName: "Audio track"; visible: root.audioTracks.length > 1; onClicked: root.showMenu(audioMenu, audioButton) }
                PlayerButton { player: root; id: fullScreenButton; symbol: root.fullScreen ? "fullscreen_exit" : "fullscreen"; accessibleName: root.fullScreen ? "Leave full screen" : "Full screen"; onClicked: root.toggleFullScreen() }
                PlayerButton { player: root; id: closeButton; objectName: "jellyfinCloseButton"; symbol: "close"; accessibleName: "Stop and close"; onClicked: root.close(false) }
            }
        }
    }

    Controls.ButtonGroup { id: subtitleChoices }
    Controls.ButtonGroup { id: audioChoices }
    UI.Menu {
        id: subtitleMenu
        width: Units.dp(320)
        onClosed: { root.forceActiveFocus(); root.revealControls(); }
        UI.MenuItem {
            Controls.ButtonGroup.group: subtitleChoices
            text: "Off"; leadingIcon: "closed_caption_off"; checkable: true
            checked: !media.subtitleVisible || !root.subtitleTracks.some(track => track.selected)
            onTriggered: media.subtitleVisible = false
        }
        Instantiator {
            model: root.subtitleTracks
            delegate: UI.MenuItem {
                required property var modelData
                Controls.ButtonGroup.group: subtitleChoices
                text: modelData.title || modelData.lang || "Subtitle " + modelData.id
                supportingText: modelData.title && modelData.lang ? modelData.lang : ""
                leadingIcon: "closed_caption"; checkable: true
                checked: media.subtitleVisible && modelData.selected
                onTriggered: { media.command(["set", "sid", modelData.id]); media.subtitleVisible = true; }
            }
            onObjectAdded: (index, object) => subtitleMenu.insertItem(index + 1, object)
            onObjectRemoved: (index, object) => subtitleMenu.removeItem(object)
        }
    }
    UI.Menu {
        id: audioMenu
        width: Units.dp(320)
        onClosed: { root.forceActiveFocus(); root.revealControls(); }
        Instantiator {
            model: root.audioTracks
            delegate: UI.MenuItem {
                required property var modelData
                Controls.ButtonGroup.group: audioChoices
                text: modelData.title || modelData.lang || "Track " + modelData.id
                supportingText: modelData.title && modelData.lang ? modelData.lang : ""
                leadingIcon: "audiotrack"; checkable: true
                checked: modelData.selected === true
                onTriggered: media.command(["set", "aid", modelData.id])
            }
            onObjectAdded: (index, object) => audioMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => audioMenu.removeItem(object)
        }
    }
}
