import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The turntable's settings: what its small button does. A choice applies as
// it is made. Bind `shown`; the scrim fades and the sheet scales in on the
// spatial spring.
DesktopDialog {
    id: root
    accessibleName: "Turntable settings"
    surfaceName: "turntableOptions"
    surfaceWidth: Units.dp(420)
    surfaceHeight: content.implicitHeight + Units.dp(32)
    property string action: "next"
    signal optionChanged(string key, var value)
    readonly property var choices: [
        {action: "next", icon: "skip_next", title: "Next track"},
        {action: "previous", icon: "skip_previous", title: "Previous track"},
        {action: "shuffle", icon: "shuffle", title: "Shuffle"},
        {action: "repeat", icon: "repeat", title: "Repeat"}
    ]

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Units.dp(16) }
        spacing: Units.dp(4)
        Item {
            Layout.fillWidth: true
            implicitHeight: Units.dp(48)
            UI.TypeText { anchors.centerIn: parent; text: "Turntable"; typescale: Typography.title.large }
            UI.IconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                variant: "standard"
                symbol: "close"
                accessibleName: "Close"
                onClicked: root.closed()
            }
        }
        UI.TypeText {
            Layout.leftMargin: Units.dp(12)
            Layout.topMargin: Units.dp(4)
            text: "Small button"
            typescale: Typography.title.small
            color: UI.Theme.primary
        }
        Repeater {
            model: root.choices
            delegate: Rectangle {
                id: choice
                required property var modelData
                readonly property bool selected: root.action === modelData.action
                objectName: "turntableAction"
                Layout.fillWidth: true
                implicitHeight: Units.dp(56)
                radius: Units.md.sys.shape.corner.large
                color: selected ? UI.Theme.secondaryContainer : choiceArea.containsMouse ? UI.Theme.surfaceContainerHigh : "transparent"
                Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingFastEffects } }
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.title
                Accessible.checked: selected
                RowLayout {
                    anchors { fill: parent; leftMargin: Units.dp(12); rightMargin: Units.dp(12) }
                    spacing: Units.dp(16)
                    Rectangle {
                        implicitWidth: Units.dp(36); implicitHeight: Units.dp(36); radius: width / 2
                        color: UI.Theme.tertiaryContainer
                        UI.MaterialIcon { anchors.centerIn: parent; icon: choice.modelData.icon; iconSize: Units.dp(20); color: UI.Theme.onTertiaryContainer }
                    }
                    UI.TypeText {
                        Layout.fillWidth: true
                        text: choice.modelData.title
                        typescale: Typography.body.large
                        color: choice.selected ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface
                    }
                    UI.RadioButton {
                        checked: choice.selected
                        onClicked: root.optionChanged("action", choice.modelData.action)
                    }
                }
                MouseArea {
                    id: choiceArea
                    anchors.fill: parent
                    z: -1
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.optionChanged("action", choice.modelData.action)
                }
            }
        }
    }
}
