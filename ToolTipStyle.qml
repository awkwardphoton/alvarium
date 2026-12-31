pragma Singleton
import QtQuick

QtObject {
    readonly property int height: Units.dp(24)
    readonly property int padding: Units.dp(8)
    readonly property int delay: 500
    readonly property int dismissDelay: 1500
    property var hoveredTooltip: null
    readonly property int topBarOffsetX: Units.dp(0)
    readonly property int boundedGap: Units.dp(4)
    readonly property int unboundedGap: Units.dp(8)
    readonly property int topBarOffsetY: boundedGap
    readonly property int shelfOffsetX: Units.dp(0)
    readonly property int shelfOffsetY: boundedGap
    readonly property color backgroundColor: Colors.inverseSurface
    readonly property color textColor: Colors.inverseOnSurface
    readonly property string fontFamily: Typography.plainFamily
}
