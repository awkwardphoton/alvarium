import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."
import "../../components" as UI
import "../bar" as Bar

// Bottom scrim and red close target shown while a picture-in-picture window
// is dragged on this screen. Hyprland does the hit testing (hypr/pip.lua);
// this surface takes no input. Keep targetBottom in step with TARGET_BOTTOM.
PanelWindow {
    id: root
    property bool dragging: false
    property bool overTarget: false
    // Global pointer position from PipDock.
    property point cursor
    // Target centre above the screen's bottom edge, in logical pixels.
    readonly property int targetBottom: 120
    readonly property real fabSize: Units.dp(64)
    readonly property var spring: Motion.md.sys.motion.spring["fast"].spatial
    // The target leans toward a window within leanRange, by up to maxLean,
    // and springs home once it leaves. Reaches a little past MAGNET_RADIUS in pip.lua.
    readonly property real leanRange: 240
    readonly property real maxLean: Units.dp(32)
    readonly property real pointerX: cursor.x - (screen?.x ?? 0)
    readonly property real pointerY: cursor.y - ((screen?.y ?? 0) + (screen?.height ?? 0) - height)
    readonly property real pullX: pointerX - width / 2
    readonly property real pullY: pointerY - (height - targetBottom)
    readonly property real pullDistance: Math.hypot(pullX, pullY)
    readonly property real leanScale: dragging && pullDistance > 0 && pullDistance < leanRange
        ? Math.min(maxLean, pullDistance * 0.35) / pullDistance : 0

    visible: dragging || scrim.opacity > 0
    color: "transparent"
    anchors.left: true
    anchors.right: true
    anchors.bottom: true
    implicitHeight: Units.dp(280)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-pip-dismiss"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Rectangle {
        id: scrim
        anchors.fill: parent
        opacity: root.dragging ? 1 : 0
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(UI.Theme.scrim.r, UI.Theme.scrim.g, UI.Theme.scrim.b, 0) }
            GradientStop { position: 1; color: Qt.rgba(UI.Theme.scrim.r, UI.Theme.scrim.g, UI.Theme.scrim.b, 0.55) }
        }
        Behavior on opacity {
            NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
    }

    UI.Reveal {
        id: fab
        shown: root.dragging
        hiddenScale: 0.6
        width: root.fabSize
        height: root.fabSize
        x: (root.width - width) / 2 + leanX
        y: root.height - root.targetBottom - height / 2 + slide + leanY
        // Rises into place as it appears.
        property real slide: shown ? 0 : Units.dp(24)
        property real leanX: root.pullX * root.leanScale
        property real leanY: root.pullY * root.leanScale
        Behavior on slide {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.01 }
        }
        Behavior on leanX {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.01 }
        }
        Behavior on leanY {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.01 }
        }

        // Halo marking the drop area while the window is over the target.
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 1.75
            height: width
            radius: width / 2
            color: UI.Theme.error
            opacity: root.overTarget ? 0.24 : 0
            scale: root.overTarget ? 1 : 0.6
            Behavior on opacity {
                NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
            }
            Behavior on scale {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.001 }
            }
        }

        Rectangle {
            id: button
            anchors.fill: parent
            radius: width / 2
            color: UI.Theme.error
            scale: root.overTarget ? 1.25 : 1
            Behavior on scale {
                enabled: !Motion.reducedMotion
                SpringAnimation { spring: Motion.qtSpring(root.spring.stiffness); damping: root.spring.damping; epsilon: 0.001 }
            }
            Bar.SurfaceElevation {
                anchors.fill: parent
                z: -1
                radius: parent.radius
                level: 3
            }
            UI.MaterialIcon {
                anchors.centerIn: parent
                icon: "close"
                iconSize: Units.dp(28)
                color: UI.Theme.onError
            }
        }
    }
}
