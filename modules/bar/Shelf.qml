import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../.."

PanelWindow {
    id: rootWindow

    // Expose screen assignment property
    property alias targetScreen: rootWindow.screen

    anchors {
        bottom: true
        left: true
        right: true
    }

    implicitHeight: Units.shelfHeight
    color: "transparent"
    WlrLayershell.namespace: "alvarium-shelf"

    Rectangle {
        anchors.fill: parent
        color: Colors.shelfSurface
        opacity: TopBarWindowState.filledScreens.includes(rootWindow.screen.name) ? 1 : ShelfStyle.opacity
        Behavior on opacity {
            enabled: !Motion.reducedMotion
            NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        topLeftRadius: Units.md.sys.shape.corner.medium
        topRightRadius: Units.md.sys.shape.corner.medium
        bottomLeftRadius: 0
        bottomRightRadius: 0
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 0
            Layout.fillHeight: true
            clip: true

        }

        ShelfAppsBox {
            screen: rootWindow.screen
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: implicitWidth
            Layout.preferredHeight: implicitHeight
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 0
            Layout.fillHeight: true
            clip: true

            RowLayout {
                anchors.fill: parent
                spacing: 20

                Item { Layout.fillWidth: true }
                ActiveWindowBox {}
            }
        }
    }
}
