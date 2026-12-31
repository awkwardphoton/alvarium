import QtQuick
import "../../components" as UI
import "../.."
import "../../ColorRoles.js" as Roles

Rectangle {
    id: root
    required property string role
    required property var scheme
    property string foregroundRole: ""
    readonly property string hex: scheme[role] || Colors.surfaceContainerHighest
    readonly property color ink: foregroundRole && scheme[foregroundRole]
        ? scheme[foregroundRole] : (Roles.contrast("#000000", hex) > Roles.contrast("#ffffff", hex) ? "#000000" : "#ffffff")
    signal copied(string value)
    property real minimumHeight: 80
    implicitHeight: Math.max(minimumHeight, labels.implicitHeight + 24)
    color: hex
    activeFocusOnTab: true
    Keys.onReturnPressed: root.copied(root.hex)
    Keys.onSpacePressed: root.copied(root.hex)
    Accessible.role: Accessible.Button
    Accessible.name: "Copy " + label(role) + ", " + hex.toUpperCase()
    Accessible.onPressAction: root.copied(root.hex)
    function label(value) {
        return value.split("_").map(word => word.charAt(0).toUpperCase() + word.slice(1)).join(" ");
    }
    Column {
        id: labels
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 6
        UI.TypeText {
            width: parent.width
            text: root.label(root.role)
            color: root.ink
            typescale: Typography.label.medium
            wrapMode: Text.WordWrap
        }
        UI.TypeText {
            text: root.hex.toUpperCase()
            color: root.ink
            typescale: Typography.body.small
            opacity: 0.85
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.copied(root.hex)
    }
    // Drawn inside: swatches sit edge to edge, so an outer ring would hide under neighbours.
    UI.FocusRing { id: ring; anchors.margins: 0; targetRadius: Math.max(0, root.radius - ring.outset); shown: root.activeFocus }
}
