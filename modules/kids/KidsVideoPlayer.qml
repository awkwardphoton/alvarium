import QtQuick
import QtMultimedia
import "../.."
import "../bar" as Bar

// Plays a video from the Watch page inside Kids Space, so there are no
// windows or menus to get lost in: one big play/pause, jumps of ten seconds
// and a way back. Controls tuck away while playing; any touch brings them back.
Item {
    id: root
    required property var space
    property bool shown: false
    property bool controlsShown: true
    readonly property bool playing: media.playbackState === MediaPlayer.PlayingState
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    onShownChanged: {
        if (shown) { media.source = space.videoItem?.url ?? ""; media.play(); reveal(); }
        else { media.stop(); media.source = ""; }
    }

    function reveal() { controlsShown = true; hideControls.restart(); }
    function toggle() { if (playing) media.pause(); else media.play(); reveal(); }
    function seek(seconds) { if (media.seekable) media.position = Math.max(0, Math.min(media.duration, media.position + seconds * 1000)); reveal(); }
    function close() { space.closeOverlay(); }
    function input(action) {
        if (action === "back") close();
        else if (action === "activate") toggle();
        else if (action === "left") seek(-10);
        else if (action === "right") seek(10);
        else reveal();
    }
    Timer { id: hideControls; interval: 3500; onTriggered: if (root.playing) root.controlsShown = false }

    MediaPlayer {
        id: media
        audioOutput: AudioOutput {}
        videoOutput: output
        onPlaybackStateChanged: if (playbackState !== MediaPlayer.PlayingState) root.controlsShown = true
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) endTimer.restart()
    }
    // Back to the Watch page a moment after the end.
    Timer { id: endTimer; interval: 1500; onTriggered: if (root.shown) root.close() }

    Rectangle { anchors.fill: parent; color: "black" }
    VideoOutput { id: output; anchors.fill: parent }
    MouseArea { anchors.fill: parent; onClicked: root.controlsShown ? root.toggle() : root.reveal() }

    Item {
        id: controls
        anchors.fill: parent
        visible: opacity > 0
        opacity: root.controlsShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }

        KidsRoundButton {
            objectName: "kidsVideoBack"
            x: Units.dp(28); y: Units.dp(28)
            size: Units.dp(72)
            symbol: "arrow_back"
            accessibleName: "Back"
            background: KidsStyle.pages[3].color
            foreground: "white"
            onClicked: root.close()
        }
        Row {
            anchors.centerIn: parent
            spacing: Units.dp(48)
            KidsRoundButton {
                anchors.verticalCenter: parent.verticalCenter
                size: Units.dp(88)
                symbol: "replay_10"
                accessibleName: "Back ten seconds"
                background: "#CCFFFFFF"
                onClicked: root.seek(-10)
            }
            KidsRoundButton {
                objectName: "kidsVideoPlay"
                size: Units.dp(132)
                symbol: root.playing ? "pause" : "play_arrow"
                accessibleName: root.playing ? "Pause" : "Play"
                background: "white"
                foreground: KidsStyle.pages[3].color
                onClicked: root.toggle()
            }
            KidsRoundButton {
                anchors.verticalCenter: parent.verticalCenter
                size: Units.dp(88)
                symbol: "forward_10"
                accessibleName: "Forward ten seconds"
                background: "#CCFFFFFF"
                onClicked: root.seek(10)
            }
        }
        // How far through: a fat bar that can be dragged or tapped.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Units.dp(40)
            height: Units.dp(18)
            radius: height / 2
            color: "#55FFFFFF"
            Rectangle {
                width: parent.width * (media.duration > 0 ? media.position / media.duration : 0)
                height: parent.height
                radius: parent.radius
                color: KidsStyle.focus
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -Units.dp(20)
                function scrub(mouse) { if (media.seekable && media.duration > 0) media.position = Math.max(0, Math.min(1, (mouse.x - Units.dp(20)) / (width - Units.dp(40)))) * media.duration; root.reveal(); }
                onPressed: mouse => scrub(mouse)
                onPositionChanged: mouse => scrub(mouse)
            }
        }
        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Units.dp(40)
            anchors.bottomMargin: Units.dp(72)
            text: root.space.videoItem?.name ?? ""
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(28)
            font.weight: Font.Bold
            color: "white"
            style: Text.Raised
            styleColor: "#66000000"
            elide: Text.ElideRight
        }
    }
}
