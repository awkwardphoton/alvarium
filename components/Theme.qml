pragma Singleton
import QtQuick
import ".."

QtObject {
    id: root
    readonly property string bodyFont: Typography.plainFamily
    readonly property string headingFont: Typography.brandFamily
    readonly property int bodySize: Typography.body.medium.pixelSize
    readonly property int labelSize: Typography.label.large.pixelSize
    readonly property int captionSize: Typography.body.small.pixelSize
    readonly property int controlHeight: Units.dp(42)
    readonly property int controlWidth: Units.dp(190)
    readonly property int smallGap: Units.dp(8)
    readonly property int contentPadding: Units.dp(20)
    readonly property real disabledOpacity: StateLayer.disabledContent
    // Canonical Material roles follow the selected shell color scheme.
    readonly property color background: Colors.background
    readonly property color surface: Colors.surface
    readonly property color surfaceDim: Colors.surfaceDim
    readonly property color surfaceBright: Colors.surfaceBright
    readonly property color surfaceContainerLowest: Colors.surfaceContainerLowest
    readonly property color surfaceContainerLow: Colors.surfaceContainerLow
    readonly property color surfaceContainer: Colors.surfaceContainer
    readonly property color surfaceContainerHigh: Colors.surfaceContainerHigh
    readonly property color surfaceContainerHighest: Colors.surfaceContainerHighest
    readonly property color _onSurface: Colors.onSurface
    readonly property alias onSurface: root._onSurface
    readonly property color surfaceVariant: Colors.surfaceVariant
    readonly property color _onSurfaceVariant: Colors.onSurfaceVariant
    readonly property alias onSurfaceVariant: root._onSurfaceVariant
    readonly property color inverseSurface: Colors.inverseSurface
    readonly property color inverseOnSurface: Colors.inverseOnSurface
    readonly property color outline: Colors.outline
    readonly property color outlineVariant: Colors.outlineVariant
    readonly property color shadow: Colors.shadow
    readonly property color scrim: Colors.scrim
    readonly property color surfaceTint: Colors.surfaceTint
    readonly property color primary: Colors.primary
    readonly property color _onPrimary: Colors.onPrimary
    readonly property alias onPrimary: root._onPrimary
    readonly property color primaryContainer: Colors.primaryContainer
    readonly property color _onPrimaryContainer: Colors.onPrimaryContainer
    readonly property alias onPrimaryContainer: root._onPrimaryContainer
    readonly property color inversePrimary: Colors.inversePrimary
    readonly property color secondary: Colors.secondary
    readonly property color _onSecondary: Colors.onSecondary
    readonly property alias onSecondary: root._onSecondary
    readonly property color secondaryContainer: Colors.secondaryContainer
    readonly property color _onSecondaryContainer: Colors.onSecondaryContainer
    readonly property alias onSecondaryContainer: root._onSecondaryContainer
    readonly property color tertiary: Colors.tertiary
    readonly property color _onTertiary: Colors.onTertiary
    readonly property alias onTertiary: root._onTertiary
    readonly property color tertiaryContainer: Colors.tertiaryContainer
    readonly property color _onTertiaryContainer: Colors.onTertiaryContainer
    readonly property alias onTertiaryContainer: root._onTertiaryContainer
    readonly property color error: Colors.error
    readonly property color _onError: Colors.onError
    readonly property alias onError: root._onError
    readonly property color errorContainer: Colors.errorContainer
    readonly property color _onErrorContainer: Colors.onErrorContainer
    readonly property alias onErrorContainer: root._onErrorContainer
    readonly property color primaryFixed: Colors.primaryFixed
    readonly property color primaryFixedDim: Colors.primaryFixedDim
    readonly property color _onPrimaryFixed: Colors.onPrimaryFixed
    readonly property alias onPrimaryFixed: root._onPrimaryFixed
    readonly property color _onPrimaryFixedVariant: Colors.onPrimaryFixedVariant
    readonly property alias onPrimaryFixedVariant: root._onPrimaryFixedVariant
    readonly property color secondaryFixed: Colors.secondaryFixed
    readonly property color secondaryFixedDim: Colors.secondaryFixedDim
    readonly property color _onSecondaryFixed: Colors.onSecondaryFixed
    readonly property alias onSecondaryFixed: root._onSecondaryFixed
    readonly property color _onSecondaryFixedVariant: Colors.onSecondaryFixedVariant
    readonly property alias onSecondaryFixedVariant: root._onSecondaryFixedVariant
    readonly property color tertiaryFixed: Colors.tertiaryFixed
    readonly property color tertiaryFixedDim: Colors.tertiaryFixedDim
    readonly property color _onTertiaryFixed: Colors.onTertiaryFixed
    readonly property alias onTertiaryFixed: root._onTertiaryFixed
    readonly property color _onTertiaryFixedVariant: Colors.onTertiaryFixedVariant
    readonly property alias onTertiaryFixedVariant: root._onTertiaryFixedVariant
    readonly property int stateDuration: Motion.durationShort3
}
