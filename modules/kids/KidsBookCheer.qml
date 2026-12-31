import QtQuick
import "../.."
import "../../components" as UI

// A burst of stars when a child finishes reading a page by themselves.
Item {
    id: root
    function play() {
        if (Motion.reducedMotion) { gentle.restart(); return; }
        for (let index = 0; index < stars.count; index++) stars.itemAt(index).fly();
        gentle.restart();
    }

    // The big star in the middle grows, then fades.
    UI.MaterialIcon {
        id: middle
        anchors.centerIn: parent
        icon: "star"
        iconSize: Units.dp(180)
        fill: 1
        color: KidsStyle.focus
        opacity: 0
        scale: 0.3
        SequentialAnimation {
            id: gentle
            ParallelAnimation {
                NumberAnimation { target: middle; property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort4) }
                SpringAnimation { target: middle; property: "scale"; from: 0.3; to: 1; spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.5; epsilon: 0.001 }
            }
            PauseAnimation { duration: 900 }
            ParallelAnimation {
                NumberAnimation { target: middle; property: "opacity"; to: 0; duration: Motion.duration(Motion.durationMedium2) }
                NumberAnimation { target: middle; property: "scale"; to: 1.3; duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.InCubic }
            }
        }
    }

    Repeater {
        id: stars
        model: 14
        delegate: UI.MaterialIcon {
            id: star
            required property int index
            readonly property real angle: index / 14 * Math.PI * 2 + (index % 2) * 0.2
            readonly property real reach: Units.dp(index % 2 ? 260 : 360)
            readonly property real startX: root.width / 2 - width / 2
            readonly property real startY: root.height / 2 - height / 2
            icon: "star"
            iconSize: Units.dp(index % 3 === 0 ? 56 : 38)
            fill: 1
            color: KidsStyle.tileColors[index % KidsStyle.tileColors.length]
            x: startX
            y: startY
            opacity: 0
            function fly() { flight.restart(); }
            ParallelAnimation {
                id: flight
                NumberAnimation { target: star; property: "x"; from: star.startX; to: star.startX + Math.cos(star.angle) * star.reach; duration: 1100; easing.type: Easing.OutCubic }
                NumberAnimation { target: star; property: "y"; from: star.startY; to: star.startY + Math.sin(star.angle) * star.reach; duration: 1100; easing.type: Easing.OutCubic }
                NumberAnimation { target: star; property: "rotation"; from: 0; to: 200; duration: 1100; easing.type: Easing.OutCubic }
                SequentialAnimation {
                    NumberAnimation { target: star; property: "opacity"; from: 0; to: 1; duration: 120 }
                    PauseAnimation { duration: 600 }
                    NumberAnimation { target: star; property: "opacity"; to: 0; duration: 380 }
                }
            }
        }
    }
}
