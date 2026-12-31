import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."

Scope {
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: root
            required property var modelData
            screen: modelData
            readonly property bool active: PanelEffects.panels.some(entry => entry.screenName === root.modelData.name)
            readonly property bool dimmed: PanelEffects.panels.some(entry => entry.screenName === root.modelData.name && entry.dim !== false)
            property real progress: dimmed ? 1 : 0
            Behavior on progress {
                enabled: !Motion.reducedMotion
                NumberAnimation {
                    duration: Motion.duration(root.dimmed ? Motion.durationMedium4 : Motion.durationShort4)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.easingStandard
                }
            }
            visible: active || progress > 0.001
            anchors { top: true; bottom: true; left: true; right: true }
            // Catch every outside click, including clicks elsewhere on the bar.
            mask: Region { item: inputArea }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "alvarium-panel-backdrop"
            // Keep the backdrop below overlay panels regardless of mapping order.
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            Item {
                id: inputArea
                width: parent.width
                height: parent.height
                MouseArea {
                    anchors.fill: parent
                    onClicked: PanelEffects.closeRequested()
                }
            }
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.285 * root.progress)
            }
        }
    }
}
