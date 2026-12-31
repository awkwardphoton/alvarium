import QtQuick
import Quickshell
import "../.."

PanelWindow {
    id: root
    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Units.topBarHeight + content.shadowExtent
    exclusiveZone: Units.topBarHeight
    mask: Region { item: content }
    color: "transparent"

    TopBarContent {
        id: content
        filled: TopBarWindowState.filledScreens.includes(root.screen.name)
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Units.topBarHeight
        Component.onCompleted: TopBarRegistry.registerBar(root.screen.name, content)
        Component.onDestruction: TopBarRegistry.unregisterBar(root.screen.name, content)
    }
}
