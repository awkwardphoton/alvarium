import QtQuick
import QtQuick.Effects
import "../.."
import "../../components" as UI

// The picture for one item: an app's icon on a bright rounded square, a
// video or book's thumbnail cut to the same shape, or a big symbol.
Item {
    id: root
    property var item: null
    property string image: ""
    property real radius: KidsStyle.tileRadius
    readonly property bool photo: !!item && item.kind !== "app" && image.length > 0
    readonly property color base: item ? (item.color ?? KidsStyle.tileColor(item.name)) : KidsStyle.card

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.base
    }
    // App icons sit inside the square with room around them.
    Image {
        visible: !!root.item && root.item.kind === "app" && root.image.length > 0
        anchors.centerIn: parent
        width: parent.width * 0.68
        height: width
        source: visible ? root.image : ""
        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: true
    }
    UI.MaterialIcon {
        visible: !!root.item && !root.photo && !(root.item.kind === "app" && root.image.length > 0)
        anchors.centerIn: parent
        icon: root.item?.symbol ?? "apps"
        iconSize: Math.round(root.width * 0.5)
        fill: 1
        color: KidsStyle.ink
    }
    Image {
        id: photo
        visible: root.photo
        anchors.fill: parent
        source: root.photo ? root.image : ""
        sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.5 }
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }
    // Videos say they play; books say they open.
    Rectangle {
        visible: !!root.item && (root.item.kind === "video" || root.item.kind === "book") && root.photo
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Units.dp(10)
        width: Math.round(root.width * 0.3); height: width; radius: width / 2
        color: "#E6FFFFFF"
        UI.MaterialIcon {
            anchors.centerIn: parent
            icon: root.item?.kind === "video" ? "play_arrow" : "menu_book"
            iconSize: Math.round(parent.width * 0.62)
            fill: 1
            color: KidsStyle.ink
        }
    }
}
