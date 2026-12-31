import QtQuick
import "../.."
import "../../components" as UI

// The current temperature in display type at any size. The degree sign is set
// apart from the digits so it can sit tight against them, as Google Sans Flex
// spaces it wide at display sizes.
Row {
    id: root
    property real size: Units.dp(48)
    property color color: UI.Theme.onSurface
    spacing: -size * 0.14
    UI.TypeText {
        text: Weather.available ? Weather.current.temperature : "--"
        typescale: Typography.display.large
        font.pixelSize: Math.round(root.size)
        lineHeight: Math.round(root.size * 1.1)
        color: root.color
    }
    UI.TypeText {
        text: "°"
        typescale: Typography.display.large
        font.pixelSize: Math.round(root.size)
        lineHeight: Math.round(root.size * 1.1)
        color: root.color
    }
}
