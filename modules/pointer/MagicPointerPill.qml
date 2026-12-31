import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../../components/assist" as Assist

// "Ask about this", as the magic pointer offers it: a pill outlined with the
// assist gradient, for the intro card's hero. Not a button.
UI.Reveal {
    id: root
    property string text: "Ask about this"
    implicitWidth: row.implicitWidth + Units.dp(36)
    implicitHeight: Units.dp(40)
    width: implicitWidth
    height: implicitHeight
    hiddenScale: 0.8
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Colors.surfaceContainerHigh
        opacity: 0.85
    }
    Assist.AssistGradient {
        anchors.fill: parent
        radius: height / 2
        outline: true
        outlineWidth: Units.dp(1.5)
        solid: true
        assistState: "listening"
        angle: 0
        position: 1
        tailLength: 1.4
    }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Spacing.space100
        Assist.AssistMark { size: Units.dp(18); assistState: "listening" }
        UI.TypeText { text: root.text; typescale: Typography.title.small; color: Colors.onSurface }
    }
}
