pragma Singleton
import QtQuick
QtObject {
 id: root
 property real scale: 1
 property real fontScale: 1
 function dp(value) { return value * Math.max(0.25,scale); }
 function sp(value) { return dp(value) * Math.max(0.5,fontScale); }
    // Material corner radius tokens: Units.md.sys.shape.corner.small.
    readonly property QtObject md: QtObject {
        readonly property QtObject sys: QtObject {
            readonly property QtObject shape: QtObject {
                readonly property QtObject corner: QtObject {
                    function full(width, height) { return root.fullRadius(width, height); }
                    readonly property int none: 0
                    readonly property int extraSmall: root.dp(4)
                    readonly property int small: root.dp(8)
                    readonly property int medium: root.dp(12)
                    readonly property int large: root.dp(16)
                    readonly property int largeIncreased: root.dp(20)
                    readonly property int extraLarge: root.dp(28)
                    readonly property int extraLargeIncreased: root.dp(32)
                    readonly property int extraExtraLarge: root.dp(48)
                }
            }
        }
    }
}
