pragma Singleton
import QtQuick
import "DesignTokens.js" as Shared

QtObject {
    id: root
    property string scheme: "standard" // standard or expressive, explicit product choice
    readonly property var profile: scheme === "expressive" ? expressive : standard
    property bool reducedMotion: false
    property real durationScale: 1
    function duration(milliseconds) { return reducedMotion ? 0 : Math.round(milliseconds * Math.max(0.1, durationScale)); }
    // Qt's spring parameter is not a physical stiffness in N/m. Preserve the
    // established visual mapping in one adapter; damping is also platform-specific.
    function qtSpring(stiffness) { return stiffness / 100; }
    // Official curve fallbacks for transitions without gesture interruption.
    function fallback(speed, category, scheme) {
        const index = speed === "fast" ? 0 : speed === "slow" ? 2 : 1;
        if (category === "effects") return {duration: duration([durationShort3, durationShort4, durationMedium2][index]),
            curve: [easingFastEffects, easingDefaultEffects, easingSlowEffects][index]};
        const expressiveScheme = scheme === "expressive";
        const curves = expressiveScheme ? [[.42,1.67,.21,.90,1,1],[.38,1.21,.22,1,1,1],[.39,1.29,.35,.98,1,1]] : [[.27,1.06,.18,1,1,1],[.27,1.06,.18,1,1,1],[.27,1.06,.18,1,1,1]];
        return {duration: duration((expressiveScheme ? [durationMedium3,durationLong2,durationLong4+durationShort1] : [durationMedium3,durationLong2,durationExtraLong1+durationShort1])[index]), curve:curves[index]};
    }
    readonly property var standard: Shared.tokens.motion.springs.standard
    readonly property var expressive: Shared.tokens.motion.springs.expressive
    readonly property var md: ({sys: {motion: {spring: {
        fast: {spatial: root.profile.fastSpatial, effects: root.profile.fastEffects},
        default: {spatial: root.profile.defaultSpatial, effects: root.profile.defaultEffects},
        slow: {spatial: root.profile.slowSpatial, effects: root.profile.slowEffects}
    }}}})
    readonly property real springFastSpatialDamping: profile.fastSpatial.damping
    readonly property real springFastSpatialStiffness: profile.fastSpatial.stiffness
    readonly property real springFastEffectsDamping: profile.fastEffects.damping
    readonly property real springFastEffectsStiffness: profile.fastEffects.stiffness
    readonly property real springDefaultSpatialDamping: profile.defaultSpatial.damping
    readonly property real springDefaultSpatialStiffness: profile.defaultSpatial.stiffness
    readonly property real springDefaultEffectsDamping: profile.defaultEffects.damping
    readonly property real springDefaultEffectsStiffness: profile.defaultEffects.stiffness
    readonly property real springSlowSpatialDamping: profile.slowSpatial.damping
    readonly property real springSlowSpatialStiffness: profile.slowSpatial.stiffness
    readonly property real springSlowEffectsDamping: profile.slowEffects.damping
    readonly property real springSlowEffectsStiffness: profile.slowEffects.stiffness
    // Material loading-indicator reference spring (physical damping ratio / stiffness).
    readonly property real springLoadingSpatialDamping: Shared.tokens.motion.loading.damping
    readonly property real springLoadingSpatialStiffness: Shared.tokens.motion.loading.stiffness

    readonly property int durationShort1: Shared.tokens.motion.durations.durationShort1
    readonly property int durationShort2: Shared.tokens.motion.durations.durationShort2
    readonly property int durationShort3: Shared.tokens.motion.durations.durationShort3
    readonly property int durationShort4: Shared.tokens.motion.durations.durationShort4

    readonly property int durationMedium1: Shared.tokens.motion.durations.durationMedium1
    readonly property int durationMedium2: Shared.tokens.motion.durations.durationMedium2
    readonly property int durationMedium3: Shared.tokens.motion.durations.durationMedium3
    readonly property int durationMedium4: Shared.tokens.motion.durations.durationMedium4

    readonly property int durationLong1: Shared.tokens.motion.durations.durationLong1
    readonly property int durationLong2: Shared.tokens.motion.durations.durationLong2
    readonly property int durationLong3: Shared.tokens.motion.durations.durationLong3
    readonly property int durationLong4: Shared.tokens.motion.durations.durationLong4

    readonly property int durationExtraLong1: Shared.tokens.motion.durations.durationExtraLong1
    readonly property int durationExtraLong2: Shared.tokens.motion.durations.durationExtraLong2
    readonly property int durationExtraLong3: Shared.tokens.motion.durations.durationExtraLong3
    readonly property int durationExtraLong4: Shared.tokens.motion.durations.durationExtraLong4

    // Official non-overshooting effects fallbacks shared by both motion schemes.
    readonly property var easingFastEffects: Shared.tokens.motion.easings.easingFastEffects
    readonly property var easingDefaultEffects: Shared.tokens.motion.easings.easingDefaultEffects
    readonly property var easingSlowEffects: Shared.tokens.motion.easings.easingSlowEffects
    readonly property var easingEmphasized: Shared.tokens.motion.easings.easingEmphasized
    readonly property var easingEmphasizedAccelerate: Shared.tokens.motion.easings.easingEmphasizedAccelerate
    readonly property var easingEmphasizedDecelerate: Shared.tokens.motion.easings.easingEmphasizedDecelerate
    readonly property var easingStandard: Shared.tokens.motion.easings.easingStandard
    readonly property var easingStandardInOut: Shared.tokens.motion.easings.easingStandardInOut
    readonly property var easingStandardAccelerate: Shared.tokens.motion.easings.easingStandardAccelerate
    readonly property var easingStandardDecelerate: Shared.tokens.motion.easings.easingStandardDecelerate
    readonly property var easingLegacy: Shared.tokens.motion.easings.easingLegacy
    readonly property var easingLegacyInOut: Shared.tokens.motion.easings.easingLegacyInOut
    readonly property var easingLegacyAccelerate: Shared.tokens.motion.easings.easingLegacyAccelerate
    readonly property var easingLegacyDecelerate: Shared.tokens.motion.easings.easingLegacyDecelerate
    readonly property var easingLinear: Shared.tokens.motion.easings.easingLinear
}
