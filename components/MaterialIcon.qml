import QtQuick
import ".."

Text {
    id: root
    property string icon: ""
    property int iconSize: Units.dp(24)
    property real fill: MaterialSymbols.fill
    property int weight: MaterialSymbols.weight
    property real grade: MaterialSymbols.grade
    property real opticalSize: MaterialSymbols.opticalSize
    readonly property var axes: MaterialSymbols.normalized({ "FILL": fill, "wght": weight, "GRAD": grade, "opsz": opticalSize })
    onAxesChanged: MaterialSymbols.request(axes)
    Component.onCompleted: MaterialSymbols.request(axes)
    FontLoader {
        id: iconFont
        source: MaterialSymbols.fontUrls[MaterialSymbols.keyFor(root.axes)] || "../assets/fonts/MaterialSymbolsOutlined.ttf"
    }

    text: icon
    visible: iconFont.status === FontLoader.Ready
    font.family: iconFont.name
    font.pixelSize: iconSize
    font.weight: axes.wght
    font.letterSpacing: 0
    renderType: Text.QtRendering
    color: Colors.onSurface

}
