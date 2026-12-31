import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.."
import "../../components" as UI

PanelWindow {
    id: root
    property var triggerItem: null
    IpcHandler {
        target: "calendar-" + (root.screen?.name ?? "default")
        function open(): void { root.open(); }
        function close(): void { root.close(); }
    }
    visible: false
    screen: triggerItem?.QsWindow.window?.screen ?? Quickshell.screens[0] ?? null
    readonly property real chipCenter: triggerItem ? triggerItem.mapToItem(null, triggerItem.width / 2, 0).x : (screen?.width ?? 1920) / 2
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible && !exitMotion.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function open() {
        card.goToday();
        exitMotion.stop();
        visible = true;
        PanelEffects.show(root, false);
        card.opacity = 0;
        card.scale = 0.94;
        enterMotion.restart();
        armGrab.restart();
    }
    function close() {
        if (!visible || exitMotion.running) return;
        enterMotion.stop();
        PanelEffects.hide(root);
        exitMotion.restart();
    }
    function toggle() { if (visible && !exitMotion.running) close(); else open(); }
    onVisibleChanged: if (!visible) { PanelEffects.hide(root); armGrab.stop(); }
    Connections {
        target: PanelEffects
        function onCloseRequested() { root.close(); }
    }
    PanelDismissArea {
        anchors.fill: parent
        panel: card
        active: root.visible && !exitMotion.running
        onDismissRequested: root.close()
    }
    Timer {
        id: armGrab
        interval: Motion.durationShort3
        onTriggered: if (root.visible && !exitMotion.running) {
            card.forceActiveFocus();
        }
    }
    ParallelAnimation {
        id: enterMotion
        NumberAnimation { target: card; property: "scale"; to: 1; duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
    ParallelAnimation {
        id: exitMotion
        NumberAnimation { target: card; property: "scale"; to: 0.94; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
        NumberAnimation { target: card; property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate }
        onFinished: root.visible = false
    }
    SystemClock { id:clock; precision:SystemClock.Minutes }
    UI.CalendarCard {
        id: card
        x: Math.max(Units.dp(16),Math.min(root.width-width-Units.dp(16),root.triggerItem ? root.triggerItem.mapToItem(null,0,0).x : Units.dp(24)))
        y: Units.topBarHeight+Units.dp(8)
        width: Math.min(Units.dp(376),root.width-Units.dp(32))
        height: implicitHeight
        today: clock.date ?? new Date()
        eventCounts: CalendarEvents.result.days ?? ({})
        transformOrigin: Item.Top
        enabled: !exitMotion.running
        focus: true
        Keys.onEscapePressed: root.close()

    }
}
