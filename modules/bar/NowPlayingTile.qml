import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl as ControlsImpl
import Quickshell
import QtQuick.Effects
import Quickshell.Wayland
import "MediaWindowMatch.js" as MediaWindowMatch
import Quickshell.Services.Mpris
import "../.."
import "../../components" as UI

Rectangle {
    id: root
    property bool keyboardControls: true
    // The lyrics toggle; the lock screen leaves it out.
    property bool lyricsButton: true
    property var player: NowPlaying.player
    property var activateAction: () => root.openPlayer()
    property var requestedPlayer: null
    property int focusAttempts: 0
    WindowFocus { id: windowFocus }
    function openPlayer() {
        if (!player) return;
        requestedPlayer=player;
        focusAttempts=0;
        PanelEffects.closeRequested();
        if (player.canRaise) player.raise();
        // Give Raise time to restore a hidden window or activate a browser tab.
        focusDelay.restart();
    }
    Timer {
        id:focusDelay
        interval:Motion.durationShort3
        onTriggered: {
            if (root.player!==root.requestedPlayer) return;
            const window=MediaWindowMatch.find(Array.from(ToplevelManager.toplevels.values),root.requestedPlayer,root.sourceEntry?.id);
            if (window) windowFocus.focus(window);
            else if (++root.focusAttempts<8) restart();
        }
    }
    function controlAt(x,y) {
        return [playButton,previousButton,nextButton,shuffleButton,progress,lyricsToggle].some(control => {
            const point=control.mapFromItem(root,x,y);
            return control.visible && point.x>=0 && point.y>=0 && point.x<control.width && point.y<control.height;
        });
    }
    readonly property bool hasArtwork: artwork.hasArtwork
    readonly property color primary: NowPlaying.scheme.primary || Colors.primary
    readonly property color onPrimary: NowPlaying.scheme.on_primary || Colors.onPrimary
    readonly property color secondaryContainer: NowPlaying.scheme.secondary_container || Colors.secondaryContainer
    readonly property color foreground: NowPlaying.scheme.on_secondary_container || Colors.onSecondaryContainer
    readonly property var sourceEntry: {
        const desktopId = player?.desktopEntry || "";
        const identity = NowPlaying.identity.toLocaleLowerCase();
        const entries = Array.from(DesktopEntries.applications.values);
        return (desktopId ? DesktopEntries.byId(desktopId) || DesktopEntries.heuristicLookup(desktopId) : null)
            || (identity ? entries.find(entry => entry.name.toLocaleLowerCase() === identity)
                || entries.find(entry => entry.name.toLocaleLowerCase().includes(identity))
                || DesktopEntries.heuristicLookup(NowPlaying.identity) : null);
    }
    readonly property string sourceIconName: sourceEntry?.icon ?? ""
    readonly property string sourceIcon: WindowIconOverrides.customIcon(player?.desktopEntry ?? "", sourceEntry?.id ?? "", sourceIconName)
        || WindowIconOverrides.iconSource(sourceIconName)
        || (sourceIconName.length > 0 && Quickshell.hasThemeIcon(sourceIconName) ? Quickshell.iconPath(sourceIconName) : "")
    implicitWidth: Units.dp(400)
    implicitHeight: Units.dp(176)
    radius: Units.md.sys.shape.corner.extraLarge
    color: root.secondaryContainer

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: roundedMask
        }
        CrossfadeArtwork {
            id: artwork
            anchors.fill: parent
            source: NowPlaying.artwork
            fillMode: Image.PreserveAspectCrop
            visible: root.hasArtwork
        }
        Rectangle {
            anchors.fill: parent
            visible: root.hasArtwork
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(Colors.scrim.r, Colors.scrim.g, Colors.scrim.b, 0.4) }
                GradientStop { position: 1; color: Qt.rgba(Colors.scrim.r, Colors.scrim.g, Colors.scrim.b, 0.8) }
            }
        }
    }
    Rectangle {
        id: roundedMask
        anchors.fill: parent
        radius: root.radius
        color: "white"
        visible: false
        layer.enabled: true
    }

    MouseArea {
        objectName:"mediaCardBackground"
        anchors.fill:parent
        acceptedButtons:Qt.LeftButton
        onClicked:mouse=> { if(!root.controlAt(mouse.x,mouse.y))root.activateAction(); }
    }
    activeFocusOnTab:root.keyboardControls && !!root.player
    Accessible.role:Accessible.Button
    Accessible.name:"Open " + (root.player?.identity || "media player")
    Accessible.onPressAction:root.activateAction()
    Keys.onReturnPressed:root.activateAction()
    Keys.onEnterPressed:root.activateAction()
    Keys.onSpacePressed:root.activateAction()

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && (root.player?.isPlaying ?? false) && (root.player?.positionSupported ?? false)
        onTriggered: root.player.positionChanged()
    }

    component MediaButton: Button {
        id: control
        property string symbol: ""
        property bool prominent: false
        implicitWidth: Units.dp(prominent ? 76 : 32)
        implicitHeight: Units.dp(prominent ? 48 : 32)
        padding: 0
        leftPadding: prominent ? Units.dp(30) : 0
        rightPadding: leftPadding
        focusPolicy: root.keyboardControls ? Qt.StrongFocus : Qt.NoFocus
        opacity: enabled ? 1 : 0.35
        background: Rectangle {
            radius: height / 2
            color: control.prominent ? root.primary : control.hovered ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.19) : "transparent"
        }
        contentItem: UI.MaterialIcon {
            icon: control.symbol
            iconSize: Units.dp(control.prominent ? 16 : 20)
            color: control.prominent ? root.onPrimary : root.foreground
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        StyledToolTip {
            visible: control.hovered
            text: control.Accessible.name
        }
    }

    Item {
        x: Units.dp(16)
        y: Units.dp(16)
        width: Units.dp(20)
        height: width
        ControlsImpl.ColorImage {
            id: sourceImage
            anchors.fill: parent
            source: root.sourceIcon
            sourceSize: Qt.size(Math.ceil(width * 3), Math.ceil(height * 3))
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            color: /\.svg(?:[?#].*)?$/i.test(root.sourceIcon) ? root.foreground : "transparent"
        }
        UI.MaterialIcon {
            anchors.centerIn: parent
            icon: "music_note"
            iconSize: Units.dp(20)
            color: root.foreground
            visible: sourceImage.status !== Image.Ready
        }
    }
    MediaButton {
        id: lyricsToggle
        objectName: "mediaLyrics"
        visible: root.lyricsButton
        x: playerChip.x - Units.dp(8) - width
        y: playerChip.y + (playerChip.height - height) / 2
        symbol: "lyrics"
        opacity: Lyrics.viewerOpen ? 1 : 0.75
        Accessible.name: Lyrics.viewerOpen ? "Hide lyrics" : "Show lyrics"
        onClicked: Lyrics.toggle()
    }
    Rectangle {
        id: playerChip
        x: root.width - Units.dp(16) - width
        y: Units.dp(16)
        width: Math.min(root.width * 0.65, playerName.implicitWidth + Units.dp(24))
        height: Units.dp(28)
        radius: height / 2
        color: root.primary
        UI.TypeText {
            id: playerName
            anchors.fill: parent
            anchors.leftMargin: Units.dp(12)
            anchors.rightMargin: Units.dp(12)
            text: NowPlaying.identity || "Now playing"
            typescale: Typography.label.small
            color: root.onPrimary
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
    Column {
        x: Units.dp(16)
        y: playButton.y + (playButton.height - height) / 2
        width: playButton.x - x - Units.dp(16)
        spacing: Spacing.space100
        UI.TypeText {
            id: mediaTitle
            width: parent.width
            text: NowPlaying.available ? (NowPlaying.trackTitle || "Unknown title") : "Nothing playing"
            typescale: Typography.label.medium
            color: root.foreground
            elide: Text.ElideRight
        }
        UI.TypeText {
            width: parent.width
            text: NowPlaying.available ? (NowPlaying.trackArtist || "Unknown artist") : "Play something to see it here"
            typescale: Typography.label.small
            color: root.foreground
            opacity: 0.85
            elide: Text.ElideRight
        }
    }
    MediaButton {
        id: playButton
        objectName:"mediaPlayPause"
        x: root.width - Units.dp(16) - width
        y: Units.dp(64)
        prominent: true
        symbol: root.player?.isPlaying ? "pause" : "play_arrow"
        enabled: root.player?.canTogglePlaying ?? false
        Accessible.name: root.player?.isPlaying ? "Pause" : "Play"
        onClicked: root.player.togglePlaying()
    }
    MediaButton {
        id: previousButton
        objectName:"mediaPrevious"
        x: Units.dp(16)
        y: progress.y + (progress.height - height) / 2
        symbol: "skip_previous"
        enabled: root.player?.canGoPrevious ?? false
        Accessible.name: "Previous track"
        onClicked: root.player.previous()
    }
    Slider {
        id: progress
        objectName:"mediaSeek"
        focusPolicy: root.keyboardControls ? Qt.StrongFocus : Qt.NoFocus
        x: previousButton.x + previousButton.width + Units.dp(24)
        y: root.height - Units.dp(31) - progressIndicator.height / 2 - height / 2
        width: Math.max(0, Math.min(Units.dp(190), root.width - Units.dp(184)))
        height: Units.dp(32)
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        from: 0
        to: Math.max(1, root.player?.length ?? 0)
        value: root.player?.position ?? 0
        enabled: (root.player?.canSeek ?? false) && (root.player?.lengthSupported ?? false) && (root.player?.positionSupported ?? false)
        Accessible.name: "Playback position"
        onMoved: if (root.player) root.player.position = value
        background: UI.Progress {
            id: progressIndicator
            x: progress.leftPadding
            y: progress.topPadding + (progress.availableHeight - height) / 2
            width: progress.availableWidth
            height: implicitHeight
            style: "linear"
            behaviour: "determinate"
            thickness: Units.dp(4)
            shape: "wavy"
            seek: true
            onSeekRequested: requestedValue => { progress.value = requestedValue * progress.to; progress.moved(); }
            animateProgress: !progress.pressed
            progressColor: root.primary
            trackColor: root.secondaryContainer
            stopColor: root.primary
            thumbColor: root.primary
            stop: true
            value: progress.position
            motionEnabled: root.player?.isPlaying ?? false
        }
        handle: Item {}
    }

    MediaButton {
        id:nextButton
        objectName:"mediaNext"
        x: progress.x + progress.width + Units.dp(24)
        y: progress.y + (progress.height - height) / 2
        symbol: "skip_next"
        enabled: root.player?.canGoNext ?? false
        Accessible.name: "Next track"
        onClicked: root.player.next()
    }
    MediaButton {
        id:shuffleButton
        objectName:"mediaShuffle"
        x: root.width - Units.dp(16) - width
        y: progress.y + (progress.height - height) / 2
        symbol: "shuffle"
        enabled: (root.player?.shuffleSupported ?? false) && (root.player?.canControl ?? false)
        opacity: enabled ? (root.player?.shuffle ? 1 : 0.6) : 0.25
        Accessible.name: root.player?.shuffle ? "Disable shuffle" : "Enable shuffle"
        onClicked: root.player.shuffle = !root.player.shuffle
    }
}
