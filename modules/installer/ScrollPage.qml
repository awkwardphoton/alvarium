import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A step: its icon, headline, explanation and illustration on the left, and
// what you choose on the right, scrolling if it is long. In a narrow window
// the headline goes on top and the illustration is left out.
Item {
    id: root
    default property alias content: column.data
    property alias spacing: column.spacing
    property alias flickable: flick
    // Shown under the scrolling part, always in view.
    property alias footer: footerColumn.data
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    // A ShapeArt kind, or "" for none.
    property string art: ""
    readonly property bool wide: width >= Units.dp(820)
    readonly property real padding: wide ? Units.dp(40) : Units.dp(28)

    ColumnLayout {
        id: side
        visible: root.wide
        x: root.padding
        y: root.padding
        width: Math.min(root.width * 0.38, Units.dp(420)) - root.padding
        height: root.height - root.padding * 2
        spacing: Units.dp(24)
        PageHeader { icon: root.icon; title: root.title; subtitle: root.subtitle; large: true }
        Item { Layout.fillHeight: true }
        ShapeArt {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(side.width, Units.dp(260))
            visible: root.art.length > 0 && side.height > Units.dp(440)
            kind: root.visible ? root.art : ""
            animate: root.visible
        }
    }

    Flickable {
        id: flick
        x: root.wide ? side.x + side.width + Units.dp(32) : 0
        width: root.width - x
        height: root.height - (footerColumn.visibleChildren.length ? footerColumn.implicitHeight + Units.dp(12) : 0)
        contentHeight: column.implicitHeight + root.padding * 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ColumnLayout {
            id: column
            x: root.wide ? 0 : root.padding
            y: root.padding
            width: Math.min(flick.width - (root.wide ? root.padding : root.padding * 2), Units.dp(760))
            spacing: Units.dp(20)
            PageHeader {
                visible: !root.wide && root.title.length > 0
                Layout.bottomMargin: Units.dp(4)
                icon: root.icon
                title: root.title
                subtitle: root.subtitle
            }
        }
    }
    // A fade at the bottom while there is more to scroll to.
    Rectangle {
        x: flick.x
        y: flick.y + flick.height - height
        width: flick.width
        height: Units.dp(40)
        opacity: flick.contentHeight > flick.height + 1 && !flick.atYEnd ? 1 : 0
        visible: opacity > 0
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(UI.Theme.surface, 0) }
            GradientStop { position: 1; color: UI.Theme.surface }
        }
        Behavior on opacity { NumberAnimation { duration: Motion.durationShort4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
    }
    ColumnLayout {
        id: footerColumn
        x: flick.x + column.x
        y: root.height - implicitHeight
        width: column.width
        spacing: Units.dp(8)
    }
    UI.ScrollBar {
        flickable: flick
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: Units.dp(4) }
    }
}
