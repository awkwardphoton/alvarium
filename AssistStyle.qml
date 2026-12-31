pragma Singleton
import QtQuick
import "DesignTokens.js" as Shared

// The look of AI-assisted content: a blue-to-violet gradient, taken from the
// AI edit bubble, with a thin, bright lavender leading edge that fades
// quickly into a diffuse blue tail. It gathers in circles and morphing
// Material shapes, and its light grows denser as the work gets more
// complex. Use it only on content a model produced or is producing, so it
// keeps meaning something.
QtObject {
    id: root
    readonly property var tokens: Shared.tokens.assist
    // States every assist component understands.
    readonly property var states: ["idle", "listening", "thinking", "generating", "done", "error"]

    // Fixed colours rather than the wallpaper palette, so assisted content
    // reads the same everywhere; light mode uses deeper tones.
    readonly property var palette: tokens.colors[ColorSettings.mode] ?? tokens.colors.dark
    readonly property color tail: palette.tail
    readonly property color body: palette.body
    readonly property color edge: palette.edge
    // The translucent overlay layer; where it crosses the core it lights the
    // third hue between them.
    readonly property color layer: palette.layer
    readonly property real layerOpacity: tokens.layerOpacity
    // Content the user wrote, before the assistant touches it.
    readonly property color neutral: Colors.role(tokens.roles.neutral)
    readonly property color errorTail: palette.errorTail
    readonly property color errorBody: palette.errorBody
    readonly property color errorEdge: palette.errorEdge
    readonly property color errorLayer: palette.errorLayer
    // Energy rising from a surface's lower edge: peak opacity, and how far up
    // it reaches as a share of the surface's height.
    readonly property real washOpacity: tokens.wash.opacity
    readonly property real washReach: tokens.wash.reach
    // The dot grid behind assisted moments that show the screen or a gesture.
    readonly property real dotSpacing: Units.dp(tokens.dots.spacing)
    readonly property real dotSize: Units.dp(tokens.dots.size)
    readonly property real dotOpacity: tokens.dots.opacity
    readonly property real dotFalloff: tokens.dots.falloff

    // Gradient stop positions, measured back from the leading edge.
    readonly property real edgeStop: tokens.gradient.edge
    readonly property real bodyStop: tokens.gradient.body
    readonly property real bodyOpacity: tokens.gradient.bodyOpacity
    readonly property real tailOpacity: tokens.gradient.tailOpacity
    readonly property real edgeWidth: Units.dp(tokens.edgeWidth)
    readonly property real glowBlur: Units.dp(tokens.glow.blur)

    readonly property real anticipationScale: tokens.anticipation.scale
    readonly property int anticipationDuration: Motion.duration(tokens.anticipation.duration)
    // The spring that releases built-up anticipation.
    readonly property var release: tokens.springs.release
    // The calm spring for returning to rest.
    readonly property var settle: tokens.springs.settle

    function tailFor(state) { return state === "error" ? errorTail : tail; }
    function bodyFor(state) { return state === "error" ? errorBody : body; }
    function edgeFor(state) { return state === "error" ? errorEdge : edge; }
    function layerFor(state) { return state === "error" ? errorLayer : layer; }
    function fade(color, alpha) { return Qt.rgba(color.r, color.g, color.b, color.a * alpha); }
    // How much light a state carries, 0 to 1: simple at rest, complex at work.
    function density(state) { return tokens.density[state] ?? 0; }
    // Peak glow opacity in a state.
    function glow(state) { return density(state) * tokens.glow.opacity; }
    // Milliseconds for one loop of a state's motion; zero for still states.
    function cycle(state) { return tokens.cycles[state] ? Motion.duration(tokens.cycles[state]) : 0; }
    // Whether the state breathes: the slow pulse that shows the assistant is
    // there at rest.
    function pulses(state) { return state === "idle"; }
    function busy(state) { return state === "listening" || state === "thinking" || state === "generating"; }
}
