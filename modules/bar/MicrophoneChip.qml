import QtQuick
import "../.."
import "../../components" as UI

Item {
    id: root
    property bool active: MicrophoneActivity.active
    property var appIds: MicrophoneActivity.appIds
    property bool quickSettingsOpen: false
    property bool introductory: false
    readonly property bool expanded: active && (introductory || quickSettingsOpen || hover.hovered)
    readonly property real expandedWidth: microphonePill.implicitWidth
    property real expansionMix: expanded ? 1 : 0
    Behavior on expansionMix {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationShort3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingFastEffects
        }
    }
    readonly property string tooltipText: "Microphone in use: " + appIds.join(", ")
    // Let the surrounding tray follow the visible chip rather than reserving empty space.
    implicitWidth: active ? (expanded ? expandedWidth : Units.dp(8)) : 0
    implicitHeight: microphonePill.implicitHeight
    visible: implicitWidth > 0.1
    opacity: active ? 1 : 0
    Behavior on opacity {
        enabled: !Motion.reducedMotion
        NumberAnimation {
            duration: Motion.duration(Motion.durationShort3)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.easingFastEffects
        }
    }
    clip: true
    onActiveChanged: {
        introductory = active;
        if (active) collapseTimer.restart(); else collapseTimer.stop();
    }
    Component.onCompleted: if (active) { introductory = true; collapseTimer.restart(); }
    Timer { id: collapseTimer; interval: 3500; onTriggered: root.introductory = false }
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        SpringAnimation {
            damping: Motion.springFastSpatialDamping
            spring: Motion.qtSpring(Motion.springFastSpatialStiffness)
        }
    }
    Rectangle {
        layer.enabled: true
        layer.effect: TopBarElevation {}
        anchors.centerIn: parent
        width: Units.dp(8)
        height: width
        radius: Units.md.sys.shape.corner.large
        color: Colors.tertiary
        antialiasing: true
        opacity: 1 - root.expansionMix
    }
    UI.StatusPill {
        id: microphonePill
        anchors.centerIn: parent
        width: root.expandedWidth
        height: root.implicitHeight
        backgroundColor: Colors.tertiary
        textColor: Colors.onTertiary
        opacity: root.expansionMix
        focusPolicy: Qt.NoFocus
        Accessible.role: Accessible.Indicator
        Accessible.name: root.tooltipText
        contentItem: UI.MaterialIcon {
            icon: "mic"
            iconSize: microphonePill.iconSize
            color: microphonePill.textColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    HoverHandler { id: hover }
    StyledToolTip { topBar: true; visible: hover.hovered && root.active; text: root.tooltipText }
    Accessible.role: Accessible.Indicator
    Accessible.name: tooltipText
}
