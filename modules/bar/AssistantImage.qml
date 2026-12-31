import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI

// An image in the assistant: a rounded thumbnail of a screenshot or copied
// image, in the prompt bar before sending and in your turn after. With
// `removable` it carries a button to take it off again.
Item {
    id: root
    property string path: ""
    property real size: Units.dp(64)
    property bool removable: false
    signal removeRequested()
    readonly property real radius: Units.md.sys.shape.corner.medium

    implicitWidth: Math.min(size * 2, size * Math.max(0.5, picture.implicitWidth / Math.max(1, picture.implicitHeight)))
    implicitHeight: size
    Accessible.role: Accessible.Graphic
    Accessible.name: path.split("/").pop().startsWith("shot-") ? "Screenshot" : "Image"

    Image {
        id: picture
        anchors.fill: parent
        visible: false
        source: root.path.length ? "file://" + root.path.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle {
        id: shape
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: picture
        maskEnabled: true
        maskSource: shape
        opacity: picture.status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: Units.dp(1)
        border.color: Colors.outlineVariant
    }
    UI.IconButton {
        visible: root.removable
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: -Units.dp(6)
        size: 0
        widthStyle: "narrow"
        variant: "tonal"
        symbol: "close"
        accessibleName: "Remove image"
        onClicked: root.removeRequested()
    }
}
