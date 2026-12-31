// Units.qml (or inside your root Window/Scope)
pragma Singleton
import QtQuick
import "DesignTokens.js" as Shared
import Quickshell

QtObject {
    id: root
    // Qt Quick coordinates are already device independent. DPR belongs to the renderer.
    property real scale: 1.0 // Optional product density, independent of screen DPR.
    property real fontScale: 1.0
    function dp(value) { return value * Math.max(0.25, scale); }
    function sp(value) { return dp(value) * Math.max(0.5, fontScale); }
    function fullRadius(width, height) { return Math.max(0, Math.min(width, height) / 2); }
    function nestedRadius(outerRadius, padding) { return Math.max(0, outerRadius - padding); }

    // Common baseline constants
    readonly property int shelfHeight: dp(56)
    readonly property int pinnedAppSize: dp(40)
    readonly property int pinnedAppSpacing: dp(ShelfStyle.iconSpacing)
    readonly property int pinnedAppSeparatorWidth: dp(2)
    readonly property int pinnedAppSeparatorHeight: dp(20)
    readonly property int pinnedAppSeparatorMargin: dp(22)
    readonly property color shelfIndicatorColor: Colors.outlineVariant
    readonly property int activeWindowIndicatorWidth: dp(12)
    readonly property int activeWindowIndicatorHeight: dp(2)
    readonly property int activeWindowIndicatorGap: dp(4)
    readonly property int topBarHeight: dp(36)
    readonly property int topBarEdgePadding: dp(30)
    readonly property int topBarTextSize: dp(16)
    readonly property int trayIconSize: dp(16)
    readonly property int trayItemSize: dp(28)
    readonly property int traySpacing: dp(8)
    readonly property int systemIconsPadding: dp(6)
    readonly property int systemIconsBackgroundHeight: dp(24)
    readonly property color systemIconsHoverColor: Colors.lightSurfaceVariant
    readonly property int notificationWidth: dp(379)
    readonly property int notificationSpacing: dp(16)
    readonly property int notificationPadding: dp(16)
    readonly property int notificationHorizontalPadding: dp(16)

    // Material corner radius tokens: Units.md.sys.shape.corner.small.
    readonly property QtObject md: QtObject {
        readonly property QtObject sys: QtObject {
            readonly property QtObject shape: QtObject {
                readonly property QtObject corner: QtObject {
                    function full(width, height) { return root.fullRadius(width, height); }
                    readonly property int none: root.dp(Shared.tokens.shape.none)
                    readonly property int extraSmall: root.dp(Shared.tokens.shape.extraSmall)
                    readonly property int small: root.dp(Shared.tokens.shape.small)
                    readonly property int medium: root.dp(Shared.tokens.shape.medium)
                    readonly property int large: root.dp(Shared.tokens.shape.large)
                    readonly property int largeIncreased: root.dp(Shared.tokens.shape.largeIncreased)
                    readonly property int extraLarge: root.dp(Shared.tokens.shape.extraLarge)
                    readonly property int extraLargeIncreased: root.dp(Shared.tokens.shape.extraLargeIncreased)
                    readonly property int extraExtraLarge: root.dp(Shared.tokens.shape.extraExtraLarge)
                }
            }
        }
    }

    // Typography
    readonly property var displayLarge: ({
        font: "Google Sans Flex",
        pixelSize: sp(57),
        weight: Font.Normal
    })
}
