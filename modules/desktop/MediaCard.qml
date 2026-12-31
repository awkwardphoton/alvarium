import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "../.."
import "../../components" as UI
import "../bar" as Bar

// What's playing, on its artwork: the player's icon and where the sound goes at
// the top; the track, play and pause, and a wavy seek bar with skipping,
// shuffle and repeat at the bottom.
Rectangle {
    id: root
    property int columns: 2
    property int rows: 3
    readonly property var player: NowPlaying.player
    readonly property bool playing: player?.isPlaying ?? false
    readonly property var scheme: NowPlaying.scheme
    readonly property bool roomy: width >= Units.dp(280)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property string output: sink ? sink.nickname || sink.description || sink.name : ""
    readonly property var sourceEntry: {
        const desktopId = player?.desktopEntry || "";
        const identity = NowPlaying.identity.toLocaleLowerCase();
        const entries = Array.from(DesktopEntries.applications.values);
        return (desktopId ? DesktopEntries.byId(desktopId) || DesktopEntries.heuristicLookup(desktopId) : null)
            || (identity ? entries.find(entry => entry.name.toLocaleLowerCase() === identity)
                || DesktopEntries.heuristicLookup(NowPlaying.identity) : null);
    }
    readonly property string sourceIconName: sourceEntry?.icon ?? ""
    readonly property string sourceIcon: WindowIconOverrides.customIcon(player?.desktopEntry ?? "", sourceEntry?.id ?? "", sourceIconName)
        || WindowIconOverrides.iconSource(sourceIconName)
        || (sourceIconName.length > 0 && Quickshell.hasThemeIcon(sourceIconName) ? Quickshell.iconPath(sourceIconName) : "")
    radius: DesktopStyle.cardRadius
    color: scheme.primary_container || UI.Theme.primaryContainer
    Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
    Accessible.role: Accessible.Grouping
    Accessible.name: NowPlaying.available ? "Now playing: " + NowPlaying.trackTitle + (NowPlaying.trackArtist ? " by " + NowPlaying.trackArtist : "") : "Nothing playing"

    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial
    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial

    Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
    // MPRIS doesn't announce position as it plays, so ask each second.
    Timer {
        interval: 1000
        repeat: true
        running: root.visible && root.playing && (root.player?.positionSupported ?? false)
        onTriggered: root.player.positionChanged()
    }

    // The artwork, darkened at the foot so the controls read over it.
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
        Image {
            id: art
            objectName: "mediaCardArt"
            anchors.fill: parent
            source: NowPlaying.artwork
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.6
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.72) }
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: Units.dp(64)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.32) }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: root.radius; color: "white"; antialiasing: true }
    }
    UI.MaterialIcon {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * 0.12
        visible: art.status !== Image.Ready
        icon: "music_note"
        iconSize: Math.min(parent.width, parent.height) * 0.3
        color: root.scheme.on_primary_container || UI.Theme.onPrimaryContainer
    }

    // The player and where the sound goes.
    Image {
        anchors { left: parent.left; top: parent.top; margins: Spacing.space200 }
        width: Units.dp(24); height: width
        visible: status === Image.Ready
        source: root.sourceIcon
        sourceSize: Qt.size(width * 2, height * 2)
    }
    Rectangle {
        objectName: "mediaCardOutput"
        anchors { right: parent.right; top: parent.top; margins: Spacing.space200 }
        visible: root.output !== ""
        width: Math.min(outputRow.implicitWidth + Units.dp(20), root.width * 0.62)
        height: Units.dp(28)
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.9)
        Accessible.role: Accessible.StaticText
        Accessible.name: "Playing on " + root.output
        Row {
            id: outputRow
            anchors { left: parent.left; leftMargin: Units.dp(10); verticalCenter: parent.verticalCenter }
            spacing: Units.dp(6)
            UI.MaterialIcon { anchors.verticalCenter: parent.verticalCenter; icon: "speaker"; iconSize: Units.dp(16); color: "#1f1f1f" }
            UI.TypeText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width * 0.62 - Units.dp(42))
                text: root.output
                typescale: Typography.label.medium
                color: "#1f1f1f"
                elide: Text.ElideRight
            }
        }
    }

    // The track, and play or pause beside it.
    Column {
        anchors { left: parent.left; right: playButton.left; bottom: controls.top; leftMargin: Units.dp(16); rightMargin: Units.dp(12); bottomMargin: Units.dp(4) }
        UI.TypeText {
            width: parent.width
            text: NowPlaying.available ? NowPlaying.trackTitle : "Nothing playing"
            typescale: Typography.emphasized.title.medium
            color: art.status === Image.Ready ? "white" : root.scheme.on_primary_container || UI.Theme.onPrimaryContainer
            elide: Text.ElideRight
        }
        UI.TypeText {
            width: parent.width
            visible: text !== ""
            text: NowPlaying.available ? NowPlaying.trackArtist : ""
            typescale: Typography.body.medium
            color: art.status === Image.Ready ? Qt.rgba(1, 1, 1, 0.8) : root.scheme.on_primary_container || UI.Theme.onPrimaryContainer
            elide: Text.ElideRight
        }
    }
    Rectangle {
        id: playButton
        objectName: "mediaCardPlay"
        anchors { right: parent.right; bottom: controls.top; rightMargin: Spacing.space200; bottomMargin: Units.dp(4) }
        width: Units.dp(48); height: width
        radius: root.playing ? width / 2 : Units.md.sys.shape.corner.medium
        Behavior on radius { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
        color: Qt.rgba(1, 1, 1, 0.92)
        scale: playArea.pressed ? 0.9 : 1
        Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }
        opacity: root.player?.canTogglePlaying ?? false ? 1 : 0.6
        Accessible.role: Accessible.Button
        Accessible.name: root.playing ? "Pause" : "Play"
        Accessible.onPressAction: playArea.clicked(null)
        UI.MaterialIcon { anchors.centerIn: parent; icon: root.playing ? "pause" : "play_arrow"; fill: 1; iconSize: Units.dp(24); color: "#1f1f1f" }
        MouseArea {
            id: playArea
            anchors.fill: parent
            enabled: root.player?.canTogglePlaying ?? false
            cursorShape: Qt.PointingHandCursor
            onClicked: root.player.togglePlaying()
        }
    }

    // Skipping round a wavy seek bar; shuffle and repeat when there is room.
    Row {
        id: controls
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Units.dp(8) }
        height: Units.dp(40)
        spacing: Units.dp(4)
        MediaCardButton {
            id: previous
            anchors.verticalCenter: parent.verticalCenter
            symbol: "skip_previous"; name: "Previous track"
            enabled: root.player?.canGoPrevious ?? false
            onClicked: root.player.previous()
        }
        UI.Progress {
            id: progress
            objectName: "mediaCardProgress"
            anchors.verticalCenter: parent.verticalCenter
            width: controls.width - (previous.width + controls.spacing) * (root.roomy ? 4 : 2)
            style: "linear"
            behaviour: "determinate"
            thickness: Units.dp(4)
            shape: "wavy"
            seek: (root.player?.canSeek ?? false) && (root.player?.lengthSupported ?? false)
            onSeekRequested: requestedValue => root.player.position = requestedValue * root.player.length
            progressColor: "white"
            trackColor: Qt.rgba(1, 1, 1, 0.3)
            stopColor: "white"
            thumbColor: "white"
            stop: false
            value: root.player?.length > 0 ? Math.min(1, root.player.position / root.player.length) : 0
            motionEnabled: root.playing
            Accessible.name: "Playback position"
        }
        MediaCardButton {
            anchors.verticalCenter: parent.verticalCenter
            symbol: "skip_next"; name: "Next track"
            enabled: root.player?.canGoNext ?? false
            onClicked: root.player.next()
        }
        MediaCardButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.roomy
            symbol: "shuffle"; name: "Shuffle"
            enabled: root.player?.shuffleSupported ?? false
            active: root.player?.shuffle ?? false
            onClicked: root.player.shuffle = !root.player.shuffle
        }
        MediaCardButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.roomy
            symbol: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"; name: "Repeat"
            enabled: root.player?.loopSupported ?? false
            active: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
            onClicked: root.player.loopState = root.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                : root.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
        }
    }
}
