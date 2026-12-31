import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root
    default property alias content: body.data
    implicitHeight: body.implicitHeight + 2 * Theme.contentPadding
    radius: Units.md.sys.shape.corner.extraLarge
    color: Theme.surfaceContainerHigh
    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.contentPadding
        spacing: Units.dp(18)
    }
}
