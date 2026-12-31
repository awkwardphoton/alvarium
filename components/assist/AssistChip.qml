import QtQuick
import QtQuick.Controls as Controls
import "../.."
import ".." as UI

// A suggestion the assistant offers: a suggestion chip led by the assist
// mark, with the assist gradient as its outline.
Controls.AbstractButton {
    id: root
    property string assistState: "done"
    readonly property real cornerRadius: Units.md.sys.shape.corner.small
    readonly property color textColor: enabled ? UI.Theme.onSurface : AssistStyle.fade(UI.Theme.onSurface, StateLayer.disabledContent)

    implicitWidth: row.implicitWidth + leftPadding + rightPadding
    implicitHeight: Units.dp(48)
    topInset: (height - Units.dp(32)) / 2
    bottomInset: topInset
    leftPadding: Units.dp(8)
    rightPadding: Units.dp(16)
    font: Typography.label.large.font
    hoverEnabled: true
    Accessible.name: "Suggested: " + text

    background: Item {
        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: UI.Theme.surfaceContainerLow
        }
        AssistGradient {
            anchors.fill: parent
            radius: root.cornerRadius
            outline: true
            outlineWidth: Units.dp(1)
            angle: Qt.application.layoutDirection === Qt.RightToLeft ? 180 : 0
            assistState: root.assistState
            opacity: root.enabled ? 1 : StateLayer.disabledContainer
            Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
        }
        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: root.textColor
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
            Behavior on opacity { NumberAnimation { duration: Motion.fallback("fast", "effects", Motion.scheme).duration } }
        }
        UI.FocusRing { targetRadius: root.cornerRadius; shown: root.visualFocus }
    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: Units.dp(32)
        Row {
            id: row
            anchors.centerIn: parent
            spacing: Units.dp(8)
            AssistMark {
                size: Units.dp(18)
                assistState: root.assistState
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: root.text
                font: root.font
                color: root.textColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
