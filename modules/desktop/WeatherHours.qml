import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// The coming forecast slots, as many as fit across the width: each shows its
// temperature over its condition over its time.
RowLayout {
    id: root
    property real slotWidth: Units.dp(48)
    spacing: 0
    Repeater {
        model: Weather.hourly.slice(0, Math.max(1, Math.floor(root.width / root.slotWidth)))
        ColumnLayout {
            id: slot
            required property var modelData
            Layout.fillWidth: true
            Layout.preferredWidth: root.slotWidth
            spacing: Units.dp(4)
            UI.TypeText {
                Layout.alignment: Qt.AlignHCenter
                text: slot.modelData.temperature + "°"
                typescale: Typography.label.large
                color: UI.Theme.onSurfaceVariant
            }
            WeatherIcon {
                Layout.alignment: Qt.AlignHCenter
                symbol: slot.modelData.symbol; code: slot.modelData.code; isDay: slot.modelData.isDay
                size: Units.dp(26)
            }
            UI.TypeText {
                Layout.alignment: Qt.AlignHCenter
                text: slot.modelData.time
                typescale: Typography.label.medium
                color: UI.Theme.onSurface
            }
        }
    }
}
