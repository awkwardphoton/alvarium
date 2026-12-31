import QtQuick
import "../.."
import "../../components" as UI

// One weather condition: the FrameWeather glyph when the font is there and has
// one, else the Material Symbol. Suns are amber and night skies take the accent.
Item {
    id: root
    property string symbol: "cloud"
    property var code: null
    property var isDay: true
    property real size: Units.dp(24)
    readonly property string glyph: Weather.glyph(symbol, code, isDay)
    readonly property bool frame: Weather.frameFontReady && glyph !== ""
    readonly property color amber: ColorSettings.mode === "dark" ? "#fdd663" : "#e8a200"
    readonly property bool sunny: ["a", "b"].includes(glyph) || ["sunny", "clear_day", "heat", "emergency_heat_2"].includes(symbol)
    readonly property color tint: sunny ? amber
        : ["e", "d", "k"].includes(glyph) ? UI.Theme.onSurface : UI.Theme.primary
    property color iconColor: tint
    implicitWidth: size
    implicitHeight: size
    Text {
        objectName: "weatherFrameGlyph"
        visible: root.frame
        anchors.centerIn: parent
        text: root.glyph
        color: root.iconColor
        // Set as one font so the weight survives the family arriving late; the
        // font is heaviest at wght 1000 and thins again beyond it.
        font: Qt.font({family: Weather.frameFontFamily, pixelSize: root.size, variableAxes: {wght: 1000}})
    }
    UI.MaterialIcon {
        visible: !root.frame
        anchors.centerIn: parent
        icon: root.symbol
        iconSize: root.size
        opticalSize: 48
        color: root.iconColor
    }
}
