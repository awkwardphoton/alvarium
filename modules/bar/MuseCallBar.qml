pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../../components" as UI

// A minimised Muse call: a floating toolbar under the top bar, like the
// capture toolbar's, with Muse's face, name and the time on the call, and
// Mute, Expand and Hang up. On the monitor that was focused when the call
// was minimised; only the bar takes input.
PanelWindow {
    id: root
    property string monitorName: ""
    readonly property bool shown: MuseCall.minimised && MuseCall.shown
    readonly property string name: Assistant.speakerName || MuseAvatar.name || "Muse"
    readonly property string detail: {
        if (MuseCall.switching || MuseCall.state === "connecting") return "Calling…";
        if (MuseCall.state === "ended") return "Call ended";
        if (MuseCall.state === "error") return "Call failed";
        const activity = MuseCall.muted ? "Muted" : ({listening: "Listening", thinking: "Thinking", speaking: "Speaking"})[MuseCall.state] ?? "";
        return MuseCall.elapsed + (activity ? " · " + activity : "");
    }

    visible: shown || bar.opacity > 0
    screen: Quickshell.screens.find(entry => entry.name === monitorName) ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-call-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: bar }

    onShownChanged: if (shown) monitorName = Hyprland.focusedMonitor?.name ?? monitorName

    SurfaceElevation {
        x: bar.x; y: bar.y; width: bar.width; height: bar.height
        scale: bar.scale; opacity: bar.opacity; transformOrigin: Item.Top
        radius: bar.radius
        level: ElevationStyle.floatingSurfaceLevel
    }
    UI.Toolbar {
        id: bar
        objectName: "museCallBar"
        variant: "floating"
        anchors.horizontalCenter: parent.horizontalCenter
        // Same gap below the top bar as the capture toolbar.
        y: Units.topBarHeight + Units.dp(8)
        implicitHeight: Units.dp(56)
        transformOrigin: Item.Top
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        Behavior on scale { NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }

        // Face, name and time; clicking them opens the call again.
        Item {
            implicitWidth: who.implicitWidth + Units.dp(8)
            implicitHeight: Units.dp(40)
            RowLayout {
                id: who
                anchors { left: parent.left; leftMargin: Units.dp(4); verticalCenter: parent.verticalCenter }
                spacing: Spacing.space150
                MuseFace {
                    Layout.preferredWidth: Units.dp(36)
                    Layout.preferredHeight: Units.dp(36)
                    shape: "circle"
                    assistState: MuseCall.assistState
                    // A speaking ring.
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + Units.dp(6); height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: Units.dp(2)
                        border.color: Colors.primary
                        opacity: MuseCall.state === "speaking" ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort4) } }
                    }
                }
                ColumnLayout {
                    spacing: 0
                    UI.TypeText { text: root.name; typescale: Typography.title.small; color: Colors.onSurface }
                    UI.TypeText {
                        objectName: "museCallBarDetail"
                        Layout.minimumWidth: Units.dp(104)
                        text: root.detail
                        typescale: Typography.label.medium
                        color: MuseCall.state === "error" ? Colors.error : Colors.onSurfaceVariant
                    }
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MuseCall.expand() }
        }
        UI.IconButton {
            objectName: "museCallBarMute"
            variant: "tonal"
            checkable: true
            checked: MuseCall.muted
            enabled: MuseCall.active && MuseCall.state !== "connecting"
            symbol: MuseCall.muted ? "mic_off" : "mic"
            accessibleName: MuseCall.muted ? "Unmute" : "Mute"
            onClicked: { checked = Qt.binding(() => MuseCall.muted); MuseCall.toggleMute(); }
            StyledToolTip { visible: parent.hovered; text: parent.accessibleName }
        }
        UI.IconButton {
            objectName: "museCallBarExpand"
            variant: "standard"
            symbol: "open_in_full"
            accessibleName: "Open the call"
            onClicked: MuseCall.expand()
            StyledToolTip { visible: parent.hovered; text: parent.accessibleName }
        }
        MuseHangUp {
            objectName: "museCallBarHangUp"
            compact: true
            implicitWidth: Units.dp(64)
            implicitHeight: Units.dp(40)
            active: MuseCall.active
            onClicked: MuseCall.active ? MuseCall.hangUp() : MuseCall.dismiss()
        }
    }
}
