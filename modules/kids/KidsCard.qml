import QtQuick
import "../.."
import "../../components" as UI

// A big rounded card on the Home page: a small title, a round badge, and
// whatever it shows. flip() turns it over to change what is on it.
Item {
    id: root
    property string title: ""
    property string symbol: ""
    property color color: KidsStyle.card
    property color titleColor: KidsStyle.ink
    property color badgeColor: "#E55BD0"
    property bool focused: false
    // Off when the card shows focus on something inside it instead.
    property bool showRing: true
    default property alias content: inner.data
    signal activated()
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: activated()

    property var flipChange: null
    function flip(change) {
        flipChange = change;
        if (Motion.reducedMotion) { change(); return; }
        flipping.restart();
    }
    SequentialAnimation {
        id: flipping
        NumberAnimation { target: turn; property: "xScale"; to: 0; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.InQuad }
        ScriptAction { script: if (root.flipChange) root.flipChange() }
        SpringAnimation { target: turn; property: "xScale"; to: 1; spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping * 0.6; epsilon: 0.001 }
    }

    Rectangle {
        id: face
        anchors.fill: parent
        radius: KidsStyle.cardRadius
        color: root.color
        transform: Scale { id: turn; origin.x: face.width / 2; xScale: 1 }
        scale: tap.pressed ? 0.95 : root.focused ? 1.04 : hover.hovered ? 1.02 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        Text {
            id: heading
            anchors.left: parent.left
            anchors.right: badge.left
            anchors.top: parent.top
            anchors.margins: Units.dp(28)
            text: root.title
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(24)
            font.weight: Font.DemiBold
            color: root.titleColor
            elide: Text.ElideRight
        }
        Rectangle {
            id: badge
            visible: root.symbol.length > 0
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Units.dp(20)
            width: Units.dp(60); height: width; radius: width / 2
            color: root.badgeColor
            UI.MaterialIcon { anchors.centerIn: parent; icon: root.symbol; iconSize: Units.dp(34); fill: 1; color: "white" }
        }
        Item {
            id: inner
            anchors.fill: parent
            anchors.topMargin: Units.dp(92)
            anchors.leftMargin: Units.dp(28)
            anchors.rightMargin: Units.dp(28)
            anchors.bottomMargin: Units.dp(28)
        }
        KidsFocusRing { shown: root.focused && root.showRing; itemRadius: face.radius }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: root.activated() }
}
