import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import "../.."
import "../../components" as UI

UI.StatusPill {
    id: root
    property bool filledBar: false
    property string layoutCode: ""
    property string layoutName: "Keyboard layout"
    text: root.layoutCode || "—"
    backgroundColor: filledBar ? Colors.surfaceContainerHigh : WindowIconOverrides.svgIconColor
    textColor: filledBar ? Colors.onSurface : WindowIconOverrides.defaultBackgroundColor
    Behavior on backgroundColor {
        enabled: !Motion.reducedMotion
        ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    Behavior on textColor {
        enabled: !Motion.reducedMotion
        ColorAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    Accessible.name: root.layoutName

    function refresh() {
        if (!query.running) query.running = true;
    }
    Component.onCompleted: refresh()
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["activelayout", "configreloaded", "deviceadded", "deviceremoved"].includes(event.name))
                root.refresh();
        }
    }
    Process {
        id: query
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? [];
                    const keyboard = keyboards.find(k => k.main) || keyboards[0];
                    if (!keyboard) { root.layoutCode = ""; return; }
                    const layouts = (keyboard.layout || "").split(",");
                    root.layoutCode = (layouts[keyboard.active_layout_index ?? 0] || layouts[0] || "").trim().toUpperCase();
                    root.layoutName = keyboard.active_keymap || root.layoutCode;
                } catch (error) { console.warn("Keyboard layout query failed:", error); }
            }
        }
    }
    HoverHandler { id: hover }
    StyledToolTip {
        visible: hover.hovered
        text: root.layoutName
    }
}
