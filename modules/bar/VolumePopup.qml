import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../.."

PanelWindow {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.ready ? sink.audio : null
    property bool armed: false
    property bool showing: false
    visible: showing || surface.opacity > 0
    color: "transparent"
    readonly property int surfaceMargin: ElevationStyle.panelPadding
    implicitWidth:surface.implicitWidth+2*surfaceMargin
    implicitHeight:surface.implicitHeight+2*surfaceMargin
    anchors.right: true
    margins.right: Units.dp(26)-root.surfaceMargin
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-volume"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region { item: surface }

    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    // Ignore initial subscription data and output changes.
    onAudioChanged: { armed = false; warmup.restart(); }
    Component.onCompleted: warmup.restart()
    Timer { id: warmup; interval: 350; onTriggered: root.armed = root.audio !== null }
    function showVolume() {
        if (!armed || !audio) return;
        // The drawer already displays volume while it is open.
        if (PanelEffects.panels.length > 0 && !showing) return;
        showing = true;
        dismiss.restart();
    }
    Connections {
        target: root.audio
        function onVolumeChanged() { root.showVolume(); }
        function onMutedChanged() { root.showVolume(); }
    }
    Timer {
        id: dismiss
        interval: 2500
        onTriggered: {
            if (pointer.hovered || surface.volumeSlider.pressed) restart();
            else root.showing = false;
        }
    }
    VolumePopupContent {
        id:surface
        anchors.fill:parent;anchors.margins:root.surfaceMargin
        audio:root.audio
        opacity:root.showing ? 1 : 0
        transform:Translate {x:(1-surface.opacity)*Units.dp(12)}
        onInteraction:root.showVolume()
        onDismissRequested:root.showing=false
        onSettingsRequested:{
            root.showing=false;
            Quickshell.execDetached(["quickshell","ipc","-p",decodeURIComponent(Qt.resolvedUrl("../../shell.qml").toString().replace(/^file:\/\//,"")),"call","settings","openPage","sound"]);
        }
        HoverHandler {id:pointer}
        Behavior on opacity {
            enabled:!Motion.reducedMotion
            NumberAnimation {
                duration:Motion.duration(root.showing ? Motion.durationShort3 : Motion.durationShort2)
                easing.type:Easing.BezierSpline
                easing.bezierCurve:root.showing ? Motion.easingEmphasizedDecelerate : Motion.easingEmphasizedAccelerate
            }
        }
    }
}
