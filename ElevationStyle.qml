pragma Singleton
import QtQuick
import "DesignTokens.js" as Shared

QtObject {
    // MD3 levels correspond to 0, 1, 3, 6, 8 and 12dp of elevation.
    // Shadow geometry follows Material Web's key + ambient shadow tokens:
    // https://github.com/material-components/material-web/blob/main/elevation/internal/_elevation.scss
    readonly property int lockScreenClockLevel:2
    readonly property int shelfIconLevel: 1
    readonly property int shelfIconHoverLevel: 1
    readonly property real shelfShadowStrength: 0.12
    readonly property int notificationShadeLevel: floatingSurfaceLevel
    readonly property int floatingSurfaceLevel: 3
    readonly property int notificationPopupLevel: floatingSurfaceLevel
    readonly property int quickSettingsLevel: floatingSurfaceLevel
    readonly property int powerMenuLevel: floatingSurfaceLevel
    readonly property int panelPadding: Units.dp(20)
    readonly property color shadowColor: Colors.shadow
    readonly property var levels: Shared.tokens.elevation.levels
    function height(level) { return Units.dp(interpolate(levels, level)); }
    // Surface hierarchy is semantic; elevation does not tint a surface automatically.
    function container(level) {
        return [Colors.surface, Colors.surfaceContainerLow, Colors.surfaceContainer,
            Colors.surfaceContainerHigh, Colors.surfaceContainerHigh, Colors.surfaceContainerHighest][Math.max(0, Math.min(5, Math.round(level)))];
    }
    function interpolate(values, level) {
        const clamped = Math.max(0, Math.min(5, level));
        const low = Math.floor(clamped), high = Math.ceil(clamped);
        return values[low] + (values[high] - values[low]) * (clamped - low);
    }
    function shadow(level, ambient) {
        return {
            y: Units.dp(interpolate(ambient ? Shared.tokens.elevation.ambient.y : Shared.tokens.elevation.key.y, level)),
            blur: Units.dp(interpolate(ambient ? Shared.tokens.elevation.ambient.blur : Shared.tokens.elevation.key.blur, level)),
            spread: Units.dp(interpolate(ambient ? Shared.tokens.elevation.ambient.spread : Shared.tokens.elevation.key.spread, level)),
            opacity: (ambient ? Shared.tokens.elevation.ambient.opacity : Shared.tokens.elevation.key.opacity) * Math.min(1, Math.max(0, level))
        };
    }
}
