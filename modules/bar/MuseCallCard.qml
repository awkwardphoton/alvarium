import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtMultimedia
import "../.."
import "../../components" as UI

// A call with your Muse (MuseCall), laid out like Google's Phone app.
// Voice: the time on the call, Muse's name, its face photo in a turning
// cookie shape (MuseAvatar), what it's saying, and
// round Mute / Video / Captions buttons over a red hang-up pill.
// Video: Muse's live video fills the card, with its name on a chip and a
// dark control bar. The card is the phone: MuseCallWindow floats it over
// the desktop at about 9:18 and drags it by `dragTarget`. Minimise leaves the
// floating call bar (MuseCallBar) instead.
Item {
    id: root
    // The item a drag on the card moves (the window's card), and its bounds.
    property Item dragTarget: null
    property real minX: 0
    property real maxX: 0
    property real minY: 0
    property real maxY: 0
    readonly property bool dragging: drag.active
    signal dropped()
    property bool captions: true
    readonly property string name: Assistant.speakerName || MuseAvatar.name || "Muse"
    readonly property bool videoMode: MuseCall.video && MuseCall.shown
    readonly property string status: {
        if (MuseCall.switching) return MuseCall.video ? "Switching to voice…" : "Switching to video…";
        if (MuseCall.state === "connecting") return "Calling…";
        if (MuseCall.state === "ended") return "Call ended" + (MuseCall.elapsed ? " · " + MuseCall.elapsed : "");
        if (MuseCall.state === "error") return MuseCall.message || "The call failed";
        return MuseCall.elapsed;
    }
    readonly property string activity: MuseCall.muted ? "You're muted"
        : ({listening: "Listening", thinking: "Thinking", speaking: "Speaking"})[MuseCall.state] ?? ""
    // The phone: its content is clipped to its rounded corners.
    Rectangle {
        id: phoneMask
        anchors.fill: phone
        radius: phone.radius
        visible: false
        layer.enabled: true
    }
    Rectangle {
        id: phone
        objectName: "museCallPhone"
        anchors.fill: parent
        radius: Units.dp(32)
        color: Colors.surface
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: phoneMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }

        // Drag the window by any part of it that isn't a button.
        DragHandler {
            id: drag
            target: root.dragTarget
            enabled: root.dragTarget !== null
            xAxis.minimum: root.minX
            xAxis.maximum: root.maxX
            yAxis.minimum: root.minY
            yAxis.maximum: root.maxY
            cursorShape: active ? Qt.ClosedHandCursor : Qt.ArrowCursor
            onActiveChanged: if (!active) root.dropped()
        }

        // ---- Voice ----------------------------------------------------------
        Item {
            id: voice
            anchors.fill: parent
            opacity: root.videoMode ? 0 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }

            UI.IconButton {
                objectName: "museCallMinimise"
                anchors { left: parent.left; top: parent.top; margins: Spacing.space150 }
                visible: MuseCall.active
                variant: "standard"
                symbol: "close_fullscreen"
                accessibleName: "Minimise the call"
                onClicked: MuseCall.minimise()
            }
            ColumnLayout {
                id: heading
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: Spacing.space300; leftMargin: Spacing.space300; rightMargin: Spacing.space300 }
                spacing: Spacing.space100
                UI.TypeText {
                    objectName: "museCallStatus"
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.status
                    typescale: Typography.body.large
                    color: MuseCall.state === "error" ? Colors.error : Colors.onSurfaceVariant
                    wrapMode: Text.WordWrap
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.name
                    typescale: Typography.headline.large
                    color: Colors.onSurface
                    elide: Text.ElideRight
                }
                UI.TypeText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Muse" + (root.activity && MuseCall.active ? " • " + root.activity : "")
                    typescale: Typography.body.large
                    color: Colors.onSurfaceVariant
                }
            }

            // Face and captions share the space between the heading and the controls.
            Item {
                anchors { top: heading.bottom; bottom: controls.top; left: parent.left; right: parent.right; topMargin: Spacing.space300; bottomMargin: Spacing.space200 }
                MuseFace {
                    id: face
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(0, (parent.height - height - captionText.reserved) / 2)
                    width: Math.max(Units.dp(96), Math.min(Units.dp(200), parent.width - Units.dp(80), parent.height - captionText.reserved))
                    height: width
                        spin: MuseCall.state === "speaking"
                    halo: true
                    assistState: MuseCall.assistState
                    scale: MuseCall.state === "speaking" ? 1.04 : 1
                    Behavior on scale { enabled: !Motion.reducedMotion; SpringAnimation { spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping } }
                }
                // What Muse is saying, newest words last.
                UI.TypeText {
                    id: captionText
                    readonly property real reserved: Units.dp(72)
                    anchors { top: face.bottom; topMargin: Spacing.space400; horizontalCenter: parent.horizontalCenter }
                    width: Math.min(parent.width - Units.dp(48), Units.dp(520))
                    visible: root.captions && MuseCall.caption.length > 0 && MuseCall.active
                    horizontalAlignment: Text.AlignHCenter
                    text: MuseCall.caption
                    typescale: Typography.body.medium
                    color: Colors.onSurfaceVariant
                    wrapMode: Text.WordWrap
                    elide: Text.ElideLeft
                    maximumLineCount: 3
                }
            }

            // Round buttons on a tonal sheet, the red hang-up pill under them.
            Rectangle {
                id: controls
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Spacing.space200 }
                height: controlsColumn.implicitHeight + 2 * Spacing.space300
                radius: Units.dp(28)
                color: Colors.surfaceContainer
                ColumnLayout {
                    id: controlsColumn
                    anchors.centerIn: parent
                    spacing: Spacing.space200
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        visible: MuseCall.active
                        spacing: Spacing.space200
                        MuseCallButton {
                            objectName: "museCallMute"
                            symbol: MuseCall.muted ? "mic_off" : "mic"
                            label: MuseCall.muted ? "Unmute" : "Mute"
                            checked: MuseCall.muted
                            enabled: !MuseCall.switching && MuseCall.state !== "connecting"
                            onClicked: MuseCall.toggleMute()
                        }
                        MuseCallButton {
                            objectName: "museCallVideo"
                            symbol: "videocam"
                            label: "Video"
                            enabled: MuseAvatar.videoCalls && !MuseCall.switching && MuseCall.state !== "connecting"
                            onClicked: MuseCall.switchMode()
                        }
                        MuseCallButton {
                            objectName: "museCallCaptions"
                            symbol: root.captions ? "closed_caption" : "closed_caption_disabled"
                            label: "Captions"
                            checked: root.captions
                            onClicked: root.captions = !root.captions
                        }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Spacing.space200
                        // Ended: call again (voice or video) or close.
                        UI.Button {
                            visible: !MuseCall.active
                            size: 1
                            variant: "tonal"
                            symbol: "call"
                            text: "Call again"
                            onClicked: { MuseCall.dismiss(); MuseCall.start(false); }
                        }
                        MuseHangUp {
                            objectName: "museCallHangUp"
                            active: MuseCall.active
                            onClicked: MuseCall.active ? MuseCall.hangUp() : MuseCall.dismiss()
                        }
                    }
                }
            }
        }

        // ---- Video ----------------------------------------------------------
        Rectangle {
            id: videoView
            anchors.fill: parent
            opacity: root.videoMode ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            color: "black"
            // Until Muse's first frames arrive, its idle loop stands in.
            MediaPlayer {
                id: idlePlayer
                source: videoView.visible ? MuseAvatar.callVideo : ""
                videoOutput: idleOutput
                loops: MediaPlayer.Infinite
                onSourceChanged: if (source.toString().length) play()
            }
            VideoOutput { id: idleOutput; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop; visible: !live.live }
            // Muse's live video: the newest frame the gadget decoded.
            MuseVideoFrames {
                id: live
                objectName: "museCallLiveVideo"
                anchors.fill: parent
                source: MuseCall.videoFrames
                running: videoView.visible
            }

            // Name chip, top left, as in Meet.
            Rectangle {
                anchors { left: parent.left; top: parent.top; margins: Spacing.space200 }
                height: Units.dp(48)
                width: chipRow.implicitWidth + Units.dp(20)
                radius: height / 2
                color: Qt.rgba(0.1, 0.1, 0.1, 0.72)
                RowLayout {
                    id: chipRow
                    anchors { left: parent.left; leftMargin: Units.dp(6); verticalCenter: parent.verticalCenter }
                    spacing: Spacing.space150
                    MuseFace { Layout.preferredWidth: Units.dp(36); Layout.preferredHeight: Units.dp(36); shape: "circle" }
                    ColumnLayout {
                        spacing: 0
                        UI.TypeText { text: root.name; typescale: Typography.title.small; color: "white" }
                        UI.TypeText {
                            text: MuseCall.state === "connecting" || MuseCall.switching ? "Connecting…"
                                : MuseCall.active ? MuseCall.elapsed + (root.activity ? " · " + root.activity : "") : root.status
                            typescale: Typography.label.small
                            color: Qt.rgba(1, 1, 1, 0.75)
                        }
                    }
                }
            }

            MuseCallDarkButton {
                anchors { right: parent.right; top: parent.top; margins: Spacing.space200 }
                // Dark, so it shows on a white background.
                color: Qt.rgba(0.1, 0.1, 0.1, 0.62)
                visible: MuseCall.active
                symbol: "close_fullscreen"
                accessibleName: "Minimise the call"
                onClicked: MuseCall.minimise()
            }

            // The control bar.
            Rectangle {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Spacing.space300 }
                width: barRow.implicitWidth + Units.dp(24)
                height: Units.dp(80)
                radius: Units.dp(28)
                color: Qt.rgba(0.14, 0.14, 0.14, 0.82)
                RowLayout {
                    id: barRow
                    anchors.centerIn: parent
                    spacing: Spacing.space200
                    MuseCallDarkButton {
                        objectName: "museCallVoice"
                        symbol: "videocam_off"
                        accessibleName: "Switch to voice"
                        enabled: MuseCall.active && !MuseCall.switching
                        onClicked: MuseCall.switchMode()
                    }
                    MuseCallDarkButton {
                        symbol: MuseCall.muted ? "mic_off" : "mic"
                        accessibleName: MuseCall.muted ? "Unmute" : "Mute"
                        checked: MuseCall.muted
                        enabled: MuseCall.active && MuseCall.state !== "connecting"
                        onClicked: MuseCall.toggleMute()
                    }
                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: Units.dp(32); color: Qt.rgba(1, 1, 1, 0.2) }
                    MuseHangUp {
                        compact: true
                        active: MuseCall.active
                        onClicked: MuseCall.active ? MuseCall.hangUp() : MuseCall.dismiss()
                    }
                }
            }
        }
    }
}
