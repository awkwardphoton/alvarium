pragma Singleton
import QtQuick
import "Palette.js" as Palette
QtObject {
 id: root
 property string mode: "light"
 // The shell's lock screen supplies its live scheme here; SDDM and greetd use Palette.js.
 property var schemeOverride: null
 readonly property var scheme: schemeOverride || Palette.schemes[mode] || Palette.schemes.light
 readonly property color background: scheme.background
 readonly property color surface: scheme.surface
 readonly property color surfaceDim: scheme.surface_dim
 readonly property color surfaceBright: scheme.surface_bright
 readonly property color surfaceContainerLowest: scheme.surface_container_lowest
 readonly property color surfaceContainerLow: scheme.surface_container_low
 readonly property color surfaceContainer: scheme.surface_container
 readonly property color surfaceContainerHigh: scheme.surface_container_high
 readonly property color surfaceContainerHighest: scheme.surface_container_highest
 readonly property color _onSurface: scheme.on_surface
 readonly property alias onSurface: root._onSurface
 readonly property color surfaceVariant: scheme.surface_variant
 readonly property color _onSurfaceVariant: scheme.on_surface_variant
 readonly property alias onSurfaceVariant: root._onSurfaceVariant
 readonly property color inverseSurface: scheme.inverse_surface
 readonly property color inverseOnSurface: scheme.inverse_on_surface
 readonly property color outline: scheme.outline
 readonly property color outlineVariant: scheme.outline_variant
 readonly property color shadow: scheme.shadow
 readonly property color scrim: scheme.scrim
 readonly property color surfaceTint: scheme.surface_tint
 readonly property color primary: scheme.primary
 readonly property color _onPrimary: scheme.on_primary
 readonly property alias onPrimary: root._onPrimary
 readonly property color primaryContainer: scheme.primary_container
 readonly property color _onPrimaryContainer: scheme.on_primary_container
 readonly property alias onPrimaryContainer: root._onPrimaryContainer
 readonly property color inversePrimary: scheme.inverse_primary
 readonly property color secondary: scheme.secondary
 readonly property color _onSecondary: scheme.on_secondary
 readonly property alias onSecondary: root._onSecondary
 readonly property color secondaryContainer: scheme.secondary_container
 readonly property color _onSecondaryContainer: scheme.on_secondary_container
 readonly property alias onSecondaryContainer: root._onSecondaryContainer
 readonly property color tertiary: scheme.tertiary
 readonly property color _onTertiary: scheme.on_tertiary
 readonly property alias onTertiary: root._onTertiary
 readonly property color tertiaryContainer: scheme.tertiary_container
 readonly property color _onTertiaryContainer: scheme.on_tertiary_container
 readonly property alias onTertiaryContainer: root._onTertiaryContainer
 readonly property color error: scheme.error
 readonly property color _onError: scheme.on_error
 readonly property alias onError: root._onError
 readonly property color errorContainer: scheme.error_container
 readonly property color _onErrorContainer: scheme.on_error_container
 readonly property alias onErrorContainer: root._onErrorContainer
 readonly property color primaryFixed: scheme.primary_fixed
 readonly property color primaryFixedDim: scheme.primary_fixed_dim
 readonly property color _onPrimaryFixed: scheme.on_primary_fixed
 readonly property alias onPrimaryFixed: root._onPrimaryFixed
 readonly property color _onPrimaryFixedVariant: scheme.on_primary_fixed_variant
 readonly property alias onPrimaryFixedVariant: root._onPrimaryFixedVariant
 readonly property color secondaryFixed: scheme.secondary_fixed
 readonly property color secondaryFixedDim: scheme.secondary_fixed_dim
 readonly property color _onSecondaryFixed: scheme.on_secondary_fixed
 readonly property alias onSecondaryFixed: root._onSecondaryFixed
 readonly property color _onSecondaryFixedVariant: scheme.on_secondary_fixed_variant
 readonly property alias onSecondaryFixedVariant: root._onSecondaryFixedVariant
 readonly property color tertiaryFixed: scheme.tertiary_fixed
 readonly property color tertiaryFixedDim: scheme.tertiary_fixed_dim
 readonly property color _onTertiaryFixed: scheme.on_tertiary_fixed
 readonly property alias onTertiaryFixed: root._onTertiaryFixed
 readonly property color _onTertiaryFixedVariant: scheme.on_tertiary_fixed_variant
 readonly property alias onTertiaryFixedVariant: root._onTertiaryFixedVariant
}
