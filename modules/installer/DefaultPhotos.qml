pragma ComponentBehavior: Bound
import QtQuick
import "../.."
import "../../components" as UI

// Alvarium's default profile photos (assets/avatars, made by
// scripts/render-default-avatars), to pick one instead of a file.
Grid {
    id: root
    property var installer
    readonly property var names: ["owl", "planet", "bouquet", "waves", "cat", "berries", "night", "citrus", "hills", "butterfly", "folds", "gem"]
    readonly property real cell: Units.dp(40)
    columns: 6
    spacing: Units.dp(8)

    Repeater {
        model: root.names
        Item {
            id: choice
            required property string modelData
            readonly property url source: Qt.resolvedUrl("../../assets/avatars/" + modelData + ".png")
            readonly property bool chosen: String(root.installer.photo) === String(source)
            width: root.cell
            height: root.cell
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData + " photo"
            Accessible.checked: chosen
            // A ring around the chosen one.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + Units.dp(6)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: Units.dp(2)
                border.color: UI.Theme.primary
                opacity: choice.chosen ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Motion.durationShort4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingDefaultEffects } }
            }
            Image {
                anchors.fill: parent
                source: choice.source
                sourceSize: Qt.size(Math.ceil(root.cell * 2), Math.ceil(root.cell * 2))
                smooth: true
                mipmap: true
                scale: hover.hovered ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: Motion.durationShort4; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.installer.photo = choice.source }
        }
    }
}
