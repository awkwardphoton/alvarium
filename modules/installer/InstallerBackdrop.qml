pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import Quickshell
import "../.."
import "../../components" as UI

// What the install ISO shows behind the installer window: its own wallpaper,
// the light wave in assets/wallpapers/installer.png (the installer's colors are
// made from it when the ISO is built), or the image ALVARIUM_INSTALLER_WALLPAPER
// names. A release picked on the GitHub step brings its own default.jpg, which
// fades in over it. Without one, a light backdrop of Alvarium shapes, turning slowly.
Rectangle {
    id: root
    readonly property string wallpaper: Quickshell.env("ALVARIUM_INSTALLER_WALLPAPER") || ""
    // The wallpaper of the release picked on the GitHub step, faded in over this one.
    property string releaseWallpaper: ""
    property real turn: 0
    gradient: Gradient {
        GradientStop { position: 0; color: UI.Theme.surfaceContainerLow }
        GradientStop { position: 1; color: UI.Theme.surfaceContainerHigh }
    }

    FrameAnimation {
        running: root.visible && !Motion.reducedMotion && !wallpaperImage.visible
        onTriggered: root.turn = (root.turn + Math.min(frameTime, 1 / 30) * 2) % 360
    }

    // Nested cookie outlines in the lower left, each turning at its own pace.
    Item {
        id: rings
        visible: !wallpaperImage.visible
        readonly property real base: Math.max(root.width, root.height) * 0.62
        x: -base * 0.28
        y: root.height - base * 0.62
        width: base
        height: base
        Repeater {
            model: 7
            ShapeOutline {
                required property int index
                anchors.centerIn: parent
                width: rings.base * (1 - index * 0.11)
                height: width
                shape: "12-sided-cookie"
                rotation: root.turn * (index % 2 ? -1 : 1) * (1 + index * 0.15) + index * 9
                color: Qt.alpha(index % 3 === 0 ? UI.Theme.primary : index % 3 === 1 ? UI.Theme.tertiary : UI.Theme.outline,
                    0.55 - index * 0.05)
                lineWidth: Math.max(1.5, rings.base * 0.004)
            }
        }
    }
    // A soft shape in the upper right.
    ControlsImpl.ColorImage {
        visible: !wallpaperImage.visible
        readonly property real size: Math.max(root.width, root.height) * 0.42
        x: root.width - size * 0.62
        y: -size * 0.45
        width: size
        height: size
        rotation: -root.turn * 0.6
        source: "../../assets/shapes/soft-burst.svg"
        sourceSize: Qt.size(Math.ceil(size), Math.ceil(size))
        color: Qt.alpha(UI.Theme.primaryContainer, 0.8)
        smooth: true
    }

    Image {
        id: wallpaperImage
        anchors.fill: parent
        visible: status === Image.Ready
        source: root.wallpaper ? "file://" + root.wallpaper : Qt.resolvedUrl("../../assets/wallpapers/installer.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(root.width, root.height)
    }
    Image {
        anchors.fill: parent
        source: root.releaseWallpaper ? "file://" + root.releaseWallpaper : ""
        opacity: root.releaseWallpaper && status === Image.Ready ? 1 : 0
        visible: opacity > 0
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(root.width, root.height)
        Behavior on opacity { NumberAnimation { duration: Motion.durationLong4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    }
}
