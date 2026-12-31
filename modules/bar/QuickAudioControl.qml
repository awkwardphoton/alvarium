import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI

ColumnLayout {
    id: root
    property var node: null
    property string title: ""
    property string symbol: "volume_up"
    readonly property var audio: node?.ready ? node.audio : null
    spacing: Units.dp(5)

    RowLayout {
        UI.TypeText {
            text: root.title
            typescale: Typography.body.small
            color: Colors.darkOnSecondaryContainer
            Layout.fillWidth: true
        }
        UI.TypeText {
            text: root.audio ? `${Math.round(root.audio.volume * 100)}%` : "Unavailable"
            typescale: Typography.label.small
            color: Colors.darkOnSecondaryContainer
        }
    }

    RowLayout {
        spacing: Spacing.space125
        UI.Sliders {
                size: UI.Sliders.Medium
            id: slider
            Layout.fillWidth: true
            enabled: root.audio !== null
            from: 0
            to: 1
            value: root.audio?.volume ?? 0
            onMoved: if (root.audio) root.audio.volume = value
            Accessible.name: root.title
        }
        Button {
            id: muteButton
            implicitWidth: Units.dp(32)
            implicitHeight: Units.dp(32)
            enabled: root.audio !== null
            onClicked: root.audio.muted = !root.audio.muted
            Accessible.name: root.audio?.muted ? `Unmute ${root.title}` : `Mute ${root.title}`
            background: Rectangle {
                radius: height / 2
                color: root.audio?.muted ? Colors.darkPrimary : Colors.darkSecondaryContainer
            }
            contentItem: UI.MaterialIcon {
                icon: root.audio?.muted ? (root.symbol === "mic" ? "mic_off" : "volume_off") : root.symbol
                color: root.audio?.muted ? Colors.darkOnPrimary : Colors.darkOnSecondaryContainer
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                iconSize: Units.dp(18)
            }
        }
    }
}
