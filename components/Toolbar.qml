import ".."
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    default property alias content: row.data
    property string variant: "docked"
    property string colorStyle: "standard"
    property int orientation: Qt.Horizontal
    property real contentPadding: Units.dp(8)
    property Component leading: null
    property Component trailing: null
    readonly property bool vertical: orientation === Qt.Vertical

    implicitWidth: vertical ? Units.dp(64) : row.implicitWidth + leadingSlot.implicitWidth + trailingSlot.implicitWidth + contentPadding * 2 + (leadingSlot.visible ? Units.dp(8) : 0) + (trailingSlot.visible ? Units.dp(8) : 0)
    implicitHeight: vertical ? row.implicitHeight + leadingSlot.implicitHeight + trailingSlot.implicitHeight + contentPadding * 2 + (leadingSlot.visible ? Units.dp(8) : 0) + (trailingSlot.visible ? Units.dp(8) : 0) : Units.dp(64)
    radius: variant === "floating" ? Math.min(width, height) / 2 : 0
    color: colorStyle === "vibrant" ? Theme.primaryContainer : Theme.surfaceContainer
    Accessible.role: Accessible.ToolBar

    Loader {
        id: leadingSlot

        visible: root.leading !== null
        sourceComponent: root.leading
        x: root.vertical ? (root.width - width) / 2 : root.contentPadding
        y: root.vertical ? root.contentPadding : (root.height - height) / 2
    }

    GridLayout {
        id: row

        x: root.vertical ? (root.width - width) / 2 : (root.width - width + (leadingSlot.visible ? leadingSlot.width + Units.dp(8) : 0) - (trailingSlot.visible ? trailingSlot.width + Units.dp(8) : 0)) / 2
        y: !root.vertical ? (root.height - height) / 2 : (root.height - height + (leadingSlot.visible ? leadingSlot.height + Units.dp(8) : 0) - (trailingSlot.visible ? trailingSlot.height + Units.dp(8) : 0)) / 2
        columns: root.vertical ? 1 : Math.max(1, children.length)
        rowSpacing: Units.dp(8)
        columnSpacing: Units.dp(8)
    }

    Loader {
        id: trailingSlot

        visible: root.trailing !== null
        sourceComponent: root.trailing
        x: root.vertical ? (root.width - width) / 2 : root.width - width - root.contentPadding
        y: root.vertical ? root.height - height - root.contentPadding : (root.height - height) / 2
    }

}
