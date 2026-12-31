import QtQuick
import "../.."

// One app, video or book in a page's grid: a big picture with its name
// under it. Grows when focused and squashes when pressed.
Item {
    id: root
    property var item: null
    property var space: null
    property bool focused: false
    property color labelColor: KidsStyle.ink
    property real artSize: KidsStyle.tileSize
    signal activated()
    implicitWidth: artSize + Units.dp(40)
    implicitHeight: artSize + Units.dp(76)
    Accessible.role: Accessible.Button
    Accessible.name: item?.name ?? ""
    Accessible.onPressAction: activated()

    Item {
        id: body
        anchors.fill: parent
        scale: tap.pressed ? 0.9 : root.focused ? 1.08 : hover.hovered ? 1.04 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping * 0.75; epsilon: 0.001 }
        }
        KidsArt {
            id: art
            anchors.horizontalCenter: parent.horizontalCenter
            y: Units.dp(8)
            width: root.artSize
            height: root.artSize
            item: root.item
            image: root.space ? root.space.imageFor(root.item) : ""
            KidsFocusRing { shown: root.focused; itemRadius: art.radius }
        }
        Text {
            anchors.top: art.bottom
            anchors.topMargin: Units.dp(12)
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            text: root.item?.name ?? ""
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(18)
            font.weight: Font.DemiBold
            color: root.labelColor
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: root.activated() }
}
