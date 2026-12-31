import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root
    property string orientation: "horizontal" // horizontal, vertical
    readonly property bool vertical: orientation === "vertical"
    property string variant: "full" // full, inset, middle-inset
    property real leftInset: variant === "inset" || variant === "middle-inset" ? Units.dp(16) : 0
    property real rightInset: variant === "middle-inset" ? Units.dp(16) : 0
    property real rightMargin: Units.dp(8)
    property real bottomMargin: Units.dp(8)
    property string supportingText: ""
    property real supportingTextSpacing: Units.dp(4)
    property color color: Theme.outlineVariant
    readonly property real thickness: Units.dp(1)
    implicitWidth: vertical ? thickness + (supportingText.length > 0 ? supportingTextSpacing + supporting.implicitWidth : 0) : 0
    implicitHeight: vertical ? (supportingText.length > 0 ? supporting.implicitHeight + leftInset + rightInset : 0)
        : thickness + (supportingText.length > 0 ? supportingTextSpacing + supporting.implicitHeight : 0)
    Layout.fillWidth: !vertical
    Layout.fillHeight: vertical
    Layout.rightMargin: rightMargin
    Layout.bottomMargin: bottomMargin
    Accessible.ignored: supportingText.length === 0
    Rectangle {
        objectName: "dividerLine"
        x: root.vertical ? 0 : root.leftInset
        y: root.vertical ? root.leftInset : 0
        width: root.vertical ? root.thickness : Math.max(0, root.width - root.leftInset - root.rightInset)
        height: root.vertical ? Math.max(0, root.height - root.leftInset - root.rightInset) : root.thickness
        color: root.color
    }
    TypeText {
        id: supporting
        x: root.vertical ? root.thickness + root.supportingTextSpacing : root.leftInset
        y: root.vertical ? root.leftInset : root.thickness + root.supportingTextSpacing
        width: Math.max(0, root.vertical ? root.width - x : root.width - root.leftInset - root.rightInset)
        visible: root.supportingText.length > 0
        text: root.supportingText
        typescale: Typography.body.small
        color: Theme.onSurfaceVariant
        wrapMode: Text.WordWrap
    }
}
