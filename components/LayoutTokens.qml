pragma Singleton
import QtQuick
import ".."

QtObject {
    readonly property real mediumWidth: Units.dp(600)
    readonly property real expandedWidth: Units.dp(840)
    readonly property real largeWidth: Units.dp(1200)
    readonly property real extraLargeWidth: Units.dp(1600)
    readonly property real compactMargin: Spacing.space200
    readonly property real expandedMargin: Spacing.space300
    readonly property real paneSpacing: Spacing.space300
    readonly property real listPaneWidth: Units.dp(320) // Alvarium navigation default; fixed content panes use fixedPaneWidth().
    readonly property real minimumDetailWidth: Units.dp(360)
    readonly property real supportingPaneWidth: Units.dp(360)
    readonly property real minimumTarget: Units.dp(48)
    readonly property var paneSnaps: [Units.dp(360), Units.dp(412)]
    function widthClass(width) {
        return width < mediumWidth ? "compact" : width < expandedWidth ? "medium"
            : width < largeWidth ? "expanded" : width < extraLargeWidth ? "large" : "extraLarge";
    }
    function isExpanded(width) { return width >= expandedWidth; }
    function margin(width) { return width < mediumWidth ? compactMargin : expandedMargin; }
    function fixedPaneWidth(width) { return Units.dp(width >= largeWidth ? 412 : 360); }
    // Density is opt-in; typography and target sizes are independent of spacing density.
    function densityHeight(height, level = 0) { return Math.max(minimumTarget, height + Units.dp(4) * Math.min(0, Math.max(-3, level))); }
    function feedColumns(width, minimumWidth = Units.dp(240), gap = paneSpacing) {
        return width < mediumWidth ? 1 : Math.max(1, Math.floor((width + gap) / (minimumWidth + gap)));
    }
}
