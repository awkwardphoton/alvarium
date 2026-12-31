import QtQuick
import "../.."

// The white pill along the bottom: one big picture per page, the current
// one in its page colour with its name underneath.
Rectangle {
    id: root
    required property var space
    readonly property real padding: Units.dp(14)
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: KidsStyle.navItemSize + Units.dp(22) + padding * 2
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: KidsStyle.card
    // Kept clear of a page's own overlays.
    visible: opacity > 0
    opacity: root.space.overlay === "" ? 1 : 0
    readonly property var fade: Motion.fallback("default", "effects", Motion.scheme)
    Behavior on opacity {
        NumberAnimation { duration: root.fade.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.fade.curve }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Units.dp(10)
        Repeater {
            model: KidsStyle.pages
            delegate: KidsNavItem {
                required property var modelData
                required property int index
                objectName: "kidsNav-" + modelData.key
                info: modelData
                selected: root.space.page === index
                focused: root.space.keyboardMode && root.space.zone === "nav" && selected && root.space.overlay === ""
                onFocusedChanged: if (focused) root.space.say(modelData.label)
                onClicked: {
                    root.space.goTo(index);
                    root.space.zone = "content";
                }
            }
        }
    }
}
