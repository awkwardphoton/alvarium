import QtQuick
import QtQuick.Effects
import Quickshell.Services.Mpris
import "../.."
import "../../components" as UI
import "../bar" as Bar

// "Turntable": the playing track's artwork as a record, with play and pause on
// a square that rounds into a circle while playing, and a small circle for
// skipping, going back, shuffle or repeat. Colors follow the artwork.
Item {
    id: root
    property int columns: 2
    property int rows: 2
    // Saved with the widget: what the small button does.
    property string action: "next"
    // The small button's icon, availability and state for each action.
    readonly property var actions: ({
        next: {icon: "skip_next", name: "Next track", enabled: player?.canGoNext ?? false, active: false},
        previous: {icon: "skip_previous", name: "Previous track", enabled: player?.canGoPrevious ?? false, active: false},
        shuffle: {icon: "shuffle", name: "Shuffle", enabled: player?.shuffleSupported ?? false, active: player?.shuffle ?? false},
        repeat: {icon: player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat", name: "Repeat",
            enabled: player?.loopSupported ?? false, active: (player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None}
    })
    readonly property var current: actions[action] ?? actions.next
    function trigger() {
        if (!player || !current.enabled) return;
        if (action === "previous") player.previous();
        else if (action === "shuffle") player.shuffle = !player.shuffle;
        // Repeat steps through off, the playlist and the track.
        else if (action === "repeat") player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
            : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
        else player.next();
    }
    readonly property var player: NowPlaying.player
    readonly property bool playing: player?.isPlaying ?? false
    readonly property var scheme: NowPlaying.scheme
    readonly property real side: Math.min(width, height)
    Accessible.role: Accessible.Grouping
    Accessible.name: NowPlaying.available ? "Now playing: " + NowPlaying.trackTitle + (NowPlaying.trackArtist ? " by " + NowPlaying.trackArtist : "") : "Nothing playing"

    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    readonly property var fastSpring: Motion.md.sys.motion.spring.fast.spatial
    readonly property var spring: Motion.md.sys.motion.spring["default"].spatial

    // The record: artwork in a circle, a little inside the widget so the buttons overlap its edge.
    Item {
        id: record
        width: root.side * 0.86
        height: width
        anchors.centerIn: parent
        // A new track dips the record and lets it spring back.
        SequentialAnimation {
            id: bounce
            NumberAnimation { target: record; property: "scale"; to: 0.92; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects }
            SpringAnimation { target: record; property: "scale"; to: 1; spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.001 }
        }
        Connections {
            target: NowPlaying
            function onArtworkChanged() { if (!Motion.reducedMotion) bounce.restart(); }
        }

        Rectangle {
            id: disc
            anchors.fill: parent
            radius: width / 2
            color: root.scheme.primary_container || UI.Theme.primaryContainer
            Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            UI.MaterialIcon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                icon: "music_note"
                iconSize: parent.width * 0.32
                color: root.scheme.on_primary_container || UI.Theme.onPrimaryContainer
            }
        }
        Image {
            id: art
            objectName: "turntableArt"
            anchors.fill: parent
            source: NowPlaying.artwork
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: circle; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
        }
        Item {
            id: circle
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Rectangle { anchors.fill: parent; radius: width / 2; color: "white"; antialiasing: true }
        }
    }

    // Play and pause: a rounded square while paused, a circle while playing.
    Rectangle {
        id: playButton
        objectName: "turntablePlay"
        width: root.side * 0.36
        height: width
        x: (root.width - root.side) / 2
        y: (root.height + root.side) / 2 - height
        radius: root.playing ? width / 2 : width * 0.3
        Behavior on radius { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.25 } }
        color: root.scheme.secondary_container || UI.Theme.secondaryContainer
        Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        scale: playArea.pressed ? 0.9 : 1
        Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }
        opacity: root.player?.canTogglePlaying ?? false ? 1 : 0.6
        Accessible.role: Accessible.Button
        Accessible.name: root.playing ? "Pause" : "Play"
        Accessible.onPressAction: playArea.clicked(null)
        Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
        UI.MaterialIcon {
            anchors.centerIn: parent
            icon: root.playing ? "pause" : "play_arrow"
            iconSize: parent.width * 0.42
            color: root.scheme.on_secondary_container || UI.Theme.onSecondaryContainer
        }
        MouseArea {
            id: playArea
            anchors.fill: parent
            enabled: root.player?.canTogglePlaying ?? false
            cursorShape: Qt.PointingHandCursor
            onClicked: root.player.togglePlaying()
        }
    }

    // The chosen action; shuffle and repeat fill in while on.
    Rectangle {
        id: nextButton
        objectName: "turntableNext"
        width: root.side * 0.24
        height: width
        radius: width / 2
        x: (root.width + root.side) / 2 - width - root.side * 0.02
        y: (root.height - root.side) / 2 + root.side * 0.06
        color: root.current.active ? (root.scheme.tertiary || UI.Theme.tertiary) : (root.scheme.tertiary_container || UI.Theme.tertiaryContainer)
        Behavior on color { ColorAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve } }
        scale: nextArea.pressed ? 0.88 : 1
        Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(root.fastSpring.stiffness); damping: root.fastSpring.damping; epsilon: 0.001 } }
        opacity: root.current.enabled ? 1 : 0.6
        Accessible.role: Accessible.Button
        Accessible.name: root.current.name + (root.action === "shuffle" || root.action === "repeat" ? (root.current.active ? ", on" : ", off") : "")
        Accessible.onPressAction: nextArea.clicked(null)
        Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: parent.radius; level: 1 }
        UI.MaterialIcon {
            anchors.centerIn: parent
            icon: root.current.icon
            iconSize: parent.width * 0.48
            color: root.current.active ? (root.scheme.on_tertiary || UI.Theme.onTertiary) : (root.scheme.on_tertiary_container || UI.Theme.onTertiaryContainer)
        }
        MouseArea {
            id: nextArea
            anchors.fill: parent
            enabled: root.current.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: root.trigger()
        }
    }
}
