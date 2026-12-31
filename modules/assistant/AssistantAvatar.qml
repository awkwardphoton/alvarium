import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI

// A character's picture in a circle, or their initial when the card has none.
Item {
    id: root
    property string name: ""
    property string source: ""
    property real size: Units.dp(40)
    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Colors.tertiaryContainer
        visible: picture.status !== Image.Ready
        UI.TypeText {
            anchors.centerIn: parent
            text: (root.name.trim()[0] || "?").toUpperCase()
            typescale: root.size > Units.dp(56) ? Typography.headline.medium : Typography.title.medium
            color: Colors.onTertiaryContainer
        }
    }
    Image {
        id: picture
        anchors.fill: parent
        visible: false
        source: root.source.length ? "file://" + root.source.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.width: root.size * 2
        fillMode: Image.PreserveAspectCrop
        // Cards are portraits: keep the face.
        verticalAlignment: Image.AlignTop
        asynchronous: true
    }
    Rectangle { id: mask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        visible: picture.status === Image.Ready
        source: picture
        maskEnabled: true
        maskSource: mask
    }
}
