import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One of the Welcome screen's two big choices: a picture, who it's for, and
// what that gets them.
Item {
    id: root
    property string symbol: ""
    property string title: ""
    property string description: ""
    property string note: ""
    property color accent: UI.Theme.primary
    property color accentContainer: UI.Theme.primaryContainer
    property bool focused: false
    signal chosen()
    implicitWidth: Units.dp(380)
    implicitHeight: Units.dp(400)
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: description
    Accessible.onPressAction: chosen()

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Units.dp(40)
        color: UI.Theme.surfaceContainerHigh
        border.width: root.focused ? Units.dp(3) : 0
        border.color: root.accent
        scale: area.pressed ? 0.96 : root.focused || area.containsMouse ? 1.03 : 1
        Behavior on scale {
            enabled: !Motion.reducedMotion
            SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Units.dp(32)
            spacing: Units.dp(14)
            Rectangle {
                Layout.preferredWidth: Units.dp(112)
                Layout.preferredHeight: Units.dp(112)
                radius: width / 2
                color: root.accentContainer
                UI.MaterialIcon { anchors.centerIn: parent; icon: root.symbol; iconSize: Units.dp(60); fill: 1; color: root.accent }
            }
            Item { Layout.preferredHeight: Units.dp(6) }
            UI.TypeText { Layout.fillWidth: true; text: root.title; typescale: Typography.headline.medium; wrapMode: Text.Wrap }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.description
                typescale: Typography.body.large
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
            Item { Layout.fillHeight: true }
            UI.TypeText {
                Layout.fillWidth: true
                text: root.note
                typescale: Typography.body.small
                color: UI.Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.chosen() }
}
