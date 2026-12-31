import QtQuick
import ".."

Rectangle {
    id: root
    property string variant: "small" // small, large
    property string text: ""
    property int count: -1 // Optional count; -1 uses text instead.
    property Item target: parent
    property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    readonly property bool large: variant === "large"
    readonly property string label: {
        const value = count >= 0 ? String(count) : text;
        if (/^\d+$/.test(value) && Number(value) > 999) return "999+";
        return Array.from(value).slice(0, 4).join("");
    }
    readonly property real anchorInset: Units.dp(large ? 12 : 6)
    readonly property point corner: target && parent
        ? parent.mapFromItem(target.parent, target.x + (mirrored ? 0 : target.width), target.y) : Qt.point(0, 0)
    x: corner.x + (mirrored ? anchorInset - width : -anchorInset)
    y: corner.y + Units.dp(large ? -2 : 0)
    implicitHeight: Units.dp(large ? 16 : 6)
    implicitWidth: !large ? Units.dp(6) : label.length <= 1 ? Units.dp(16)
        : Math.min(Units.dp(34), Math.max(Units.dp(16), caption.implicitWidth + Units.dp(8)))
    radius: Units.dp(large ? 8 : 3)
    color: Theme.error
    z: 10
    Accessible.role: Accessible.StaticText
    Accessible.name: large ? label : "New notification"
    TypeText {
        id: caption
        anchors.centerIn: parent
        width: Math.max(0, root.width - Units.dp(8))
        text: root.label
        visible: root.large
        typescale: Typography.label.small
        color: Theme.onError
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        // Small badges have no room for a caption; fitting it would ask for a zero font size.
        fontSizeMode: root.large ? Text.Fit : Text.FixedSize
        minimumPointSize: 6
        maximumLineCount: 1
    }
}
