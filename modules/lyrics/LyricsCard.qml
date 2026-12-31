pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import "../.."
import "../bar"
import "../../components" as UI

// The lyrics viewer's card: what is playing, then its lyrics with the line
// being sung in the middle, or why there are none. Drag it by its header.
UI.Reveal {
    id: card
    objectName: "lyricsCard"
    // Drag bounds, in the parent's coordinates.
    property real minX: 0
    property real maxX: 0
    property real minY: 0
    property real maxY: 0
    readonly property bool dragging: drag.active || headerDrag.active
    signal dropped()
    readonly property real radius: surface.radius
    shown: Lyrics.viewerOpen
    hiddenScale: 0.92
    // The same size as the now-playing card.
    width: Units.dp(400)
    height: Units.dp(176)

    // The media card's look: the artwork palette's container, the artwork
    // behind a scrim, and its foreground on top.
    readonly property color container: NowPlaying.scheme.secondary_container || Colors.secondaryContainer
    readonly property color foreground: NowPlaying.scheme.on_secondary_container || Colors.onSecondaryContainer
    readonly property color accent: NowPlaying.scheme.primary || Colors.primary
    readonly property color onAccent: NowPlaying.scheme.on_primary || Colors.onPrimary

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: Units.md.sys.shape.corner.extraLarge
        color: card.container
        clip: true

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
                visible: artwork.hasArtwork
            }
            Rectangle {
                anchors.fill: parent
                visible: artwork.hasArtwork
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(Colors.scrim.r, Colors.scrim.g, Colors.scrim.b, 0.55) }
                    GradientStop { position: 1; color: Qt.rgba(Colors.scrim.r, Colors.scrim.g, Colors.scrim.b, 0.8) }
                }
            }
        }
        Rectangle {
            id: roundedMask
            anchors.fill: parent
            radius: surface.radius
            color: "white"
            visible: false
            layer.enabled: true
        }

        // Drag the card by its header, or anywhere while there are no lyrics
        // to scroll; dragging the lyrics scrolls them instead.
        DragHandler {
            id: drag
            target: card
            enabled: body.view !== "synced" && body.view !== "plain"
            xAxis.minimum: card.minX
            xAxis.maximum: card.maxX
            yAxis.minimum: card.minY
            yAxis.maximum: card.maxY
            onActiveChanged: if (!active) card.dropped()
        }

        // Header: what is playing, and close.
        Item {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: Units.dp(48)
            DragHandler {
                id: headerDrag
                target: card
                xAxis.minimum: card.minX
                xAxis.maximum: card.maxX
                yAxis.minimum: card.minY
                yAxis.maximum: card.maxY
                onActiveChanged: if (!active) card.dropped()
            }
            UI.MaterialIcon {
                id: headerIcon
                x: Units.dp(16)
                anchors.verticalCenter: parent.verticalCenter
                icon: "lyrics"
                iconSize: Units.dp(20)
                color: card.foreground
            }
            UI.TypeText {
                anchors { left: headerIcon.right; leftMargin: Spacing.space100; right: closeButton.left; verticalCenter: parent.verticalCenter }
                text: !Lyrics.hasTrack ? "Lyrics" : [NowPlaying.trackTitle, NowPlaying.trackArtist,
                    Lyrics.status === "found" && !Lyrics.synced && !Lyrics.instrumental ? "Not synced" : ""]
                    .filter(part => part).join(" · ")
                typescale: Typography.label.medium
                color: card.foreground
                opacity: 0.85
                elide: Text.ElideRight
            }
            UI.IconButton {
                id: closeButton
                objectName: "lyricsClose"
                anchors { right: parent.right; rightMargin: Units.dp(4); verticalCenter: parent.verticalCenter }
                size: 0
                variant: "standard"
                symbol: "close"
                iconColor: card.foreground
                accessibleName: "Close lyrics"
                onClicked: Lyrics.viewerOpen = false
            }
        }

        Item {
            id: body
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom }
            readonly property string view: !Lyrics.hasTrack ? "idle"
                : Lyrics.status === "loading" || Lyrics.status === "idle" ? "loading"
                : Lyrics.status === "error" ? "error"
                : Lyrics.status === "missing" ? "missing"
                : Lyrics.instrumental && !Lyrics.synced ? "instrumental"
                : Lyrics.synced ? "synced" : "plain"

            LyricsMessage {
                foreground: card.foreground
                anchors.fill: parent
                shown: body.view === "idle"
                symbol: "music_off"
                title: "Nothing playing"
                detail: "Play a song to see its lyrics here"
            }
            LyricsMessage {
                foreground: card.foreground
                anchors.fill: parent
                shown: body.view === "loading"
                loading: true
                title: "Finding lyrics"
            }
            LyricsMessage {
                foreground: card.foreground
                objectName: "lyricsMissing"
                anchors.fill: parent
                shown: body.view === "missing"
                symbol: "lyrics"
                title: "No lyrics found"
                detail: "LRCLIB has no lyrics for this song"
            }
            LyricsMessage {
                foreground: card.foreground
                anchors.fill: parent
                shown: body.view === "error"
                symbol: "cloud_off"
                title: "Couldn't reach LRCLIB"
                detail: "Lyrics will load when you're back online"
            }
            LyricsMessage {
                foreground: card.foreground
                anchors.fill: parent
                shown: body.view === "instrumental"
                symbol: "piano"
                title: "Instrumental"
            }

            // Synced: the line being sung sits in the middle while following.
            // Scrolling (wheel or drag) stops following until "Back to current".
            UI.Reveal {
                id: syncedView
                objectName: "lyricsSynced"
                anchors.fill: parent
                shown: body.view === "synced"
                hiddenScale: 0.98
                clip: true
                // Lines fade out toward the edges instead of being cut off.
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: edgeFade
                    maskThresholdMin: 0
                    maskSpreadAtMin: 1
                }
                property bool following: true
                readonly property var spring: Motion.md.sys.motion.spring["slow"].spatial
                // itemAt() doesn't notify, so also re-read as the Repeater adds lines.
                readonly property Item focusItem: {
                    void lineColumn.children;
                    return lineRepeater.count > 0
                        ? lineRepeater.itemAt(Math.max(0, Math.min(lineRepeater.count - 1, Lyrics.currentIndex))) : null;
                }
                // Where the view scrolls to follow: the sung line just above the
                // middle, or the first line a little below it before it starts.
                readonly property real followY: !focusItem ? 0
                    : lineColumn.y + focusItem.y + focusItem.height / 2
                        - height * (Lyrics.currentIndex < 0 ? 0.62 : 0.45)
                function follow(animated) {
                    following = true;
                    if (animated && !Motion.reducedMotion) {
                        followMotion.to = followY;
                        followMotion.restart();
                    } else {
                        followMotion.stop();
                        lineFlick.contentY = followY;
                    }
                }
                onFollowYChanged: if (following) follow(visible)
                Connections {
                    target: Lyrics
                    // A new song starts at its top, following.
                    function onLinesChanged() { syncedView.follow(false); }
                }
                SpringAnimation {
                    id: followMotion
                    target: lineFlick
                    property: "contentY"
                    spring: Motion.qtSpring(syncedView.spring.stiffness)
                    damping: syncedView.spring.damping
                    epsilon: 0.25
                }
                Flickable {
                    id: lineFlick
                    objectName: "lyricsFlick"
                    anchors.fill: parent
                    contentWidth: width
                    // Half a view of room above and below, so the first and last
                    // lines can sit in the middle too.
                    contentHeight: lineColumn.height + height * 2
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick
                    onMovementStarted: { followMotion.stop(); syncedView.following = false; }
                    Column {
                        id: lineColumn
                        objectName: "lyricsLines"
                        x: Units.dp(16)
                        y: lineFlick.height
                        width: lineFlick.width - Units.dp(16) * 2
                        spacing: Spacing.space100
                        Repeater {
                            id: lineRepeater
                            model: Lyrics.synced ? Lyrics.lines : []
                            delegate: LyricsLine {
                                width: lineColumn.width
                                currentIndex: Lyrics.currentIndex
                                following: syncedView.following
                                seekable: Lyrics.canSeek
                                foreground: card.foreground
                                onSeekRequested: timeMs => { Lyrics.seek(timeMs); syncedView.follow(true); }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: edgeFade
                anchors.fill: syncedView
                visible: false
                layer.enabled: true
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.22; color: "white" }
                    GradientStop { position: 0.78; color: "white" }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            // Back to the sung line; over the bottom fade, so the card keeps its size.
            UI.Reveal {
                objectName: "lyricsBackToCurrent"
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Units.dp(12) }
                width: pillRow.implicitWidth + Units.dp(24)
                height: Units.dp(32)
                shown: syncedView.shown && !syncedView.following
                hiddenScale: 0.8
                speed: "fast"
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: card.accent
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: card.onAccent
                        opacity: pillTap.pressed ? 0.1 : pillHover.hovered ? 0.08 : 0
                    }
                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: Units.dp(6)
                        UI.MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "vertical_align_center"
                            iconSize: Units.dp(18)
                            color: card.onAccent
                        }
                        UI.TypeText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Back to current"
                            typescale: Typography.label.large
                            color: card.onAccent
                        }
                    }
                    HoverHandler { id: pillHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: pillTap; onTapped: syncedView.follow(true) }
                    Accessible.role: Accessible.Button
                    Accessible.name: "Back to current line"
                    Accessible.onPressAction: syncedView.follow(true)
                }
            }

            // Plain: scroll it yourself.
            UI.Reveal {
                anchors.fill: parent
                shown: body.view === "plain"
                hiddenScale: 0.98
                Flickable {
                    id: plainFlick
                    anchors.fill: parent
                    anchors.bottomMargin: Spacing.space200
                    clip: true
                    contentHeight: plainText.height
                    boundsBehavior: Flickable.StopAtBounds
                    UI.TypeText {
                        id: plainText
                        x: Units.dp(16)
                        width: plainFlick.width - Units.dp(16) * 2
                        text: Lyrics.plain
                        typescale: Typography.body.large
                        color: card.foreground
                        wrapMode: Text.Wrap
                    }
                }
            }
        }
    }
}
