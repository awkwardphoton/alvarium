import "../.."
import "../../components" as UI
import QtQuick
import QtQuick.Window
import QtQuick.Effects

Rectangle {
    id: root

    property string placeholderIcon:"music_note"
    property url source: ""
    property int fillMode: Image.PreserveAspectCrop
    property real iconSize: Units.dp(40)
    readonly property int imageStatus: image.status

    implicitWidth: Units.dp(64)
    implicitHeight: implicitWidth
    radius: Units.md.sys.shape.corner.medium
    color: UI.Theme.secondaryContainer

    UI.MaterialIcon {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        icon:root.placeholderIcon
        iconSize: root.iconSize
        color: UI.Theme.onSecondaryContainer
        Accessible.ignored: true
    }

    Image {
        id: image

        anchors.fill: parent
        source: root.source
        sourceSize:Qt.size(Math.max(1,Math.ceil(root.width*Screen.devicePixelRatio)),Math.max(1,Math.ceil(root.height*Screen.devicePixelRatio)))
        fillMode: root.fillMode
        asynchronous: true
        layer.enabled: true
        Accessible.ignored: true

        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
        }

    }

    Rectangle {
        id: mask

        anchors.fill: parent
        radius: root.radius
        color: "white"
        visible: false
        layer.enabled: true
    }

}
