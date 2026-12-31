pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland
import "../.."

Item {
    id: root
    implicitWidth: icons.implicitWidth
    implicitHeight: Units.pinnedAppSize
    readonly property int activeIndex: Array.from(ToplevelManager.toplevels.values)
        .indexOf(ToplevelManager.activeToplevel)
    property bool indicatorPositioned: false

    function moveIndicator() {
        // Focus can briefly be null between windows; retain the previous position.
        if (activeIndex < 0 || !indicator || !movement) return;
        const targetX = activeIndex * (Units.pinnedAppSize + Units.pinnedAppSpacing)
            + (Units.pinnedAppSize - indicator.width) / 2;
        movement.stop();
        if (!indicatorPositioned) {
            indicator.x = targetX;
            indicatorPositioned = true;
        } else {
            movement.from = indicator.x;
            movement.to = targetX;
            movement.start();
        }
    }

    onActiveIndexChanged: moveIndicator()
    Component.onCompleted: moveIndicator()

    Row {
        id: icons
        spacing: Units.pinnedAppSpacing

        Repeater {
            model: ToplevelManager.toplevels

            delegate: WindowLauncher {
                required property var modelData
                window: modelData
            }
        }
    }

    Rectangle {
        id: indicator
        visible: root.activeIndex >= 0
        y: Units.pinnedAppSize + Units.activeWindowIndicatorGap
        width: Units.activeWindowIndicatorWidth
        height: Units.activeWindowIndicatorHeight
        radius: height / 2
        color: Units.shelfIndicatorColor

    }

    NumberAnimation {
        id: movement
        target: indicator
        property: "x"
        duration: Motion.duration(Motion.durationShort4)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Motion.easingStandardDecelerate
    }
}
