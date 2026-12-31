import QtQuick
import QtQuick.Shapes
import "../.."

// The directional assist gradient: blue at the tail, violet in the body and
// a thin, bright lavender leading edge, pointing the way the energy moves.
// By default the tail fades out; `solid` keeps it opaque, as for a word the
// assistant wrote. Fills a rounded rectangle, or only its outline when
// `outline` is set.
Shape {
    id: root
    // Direction the energy flows, in degrees; 0 points right, 90 down.
    property real angle: 0
    // Where the leading edge sits along that direction: 0 at the start of the
    // item, 1 at its far side. Animate it past 1 + tailLength to sweep through.
    property real position: 1
    // Length of the tail behind the edge, as a fraction of the item's extent.
    property real tailLength: 1
    property real radius: 0
    property bool outline: false
    property real outlineWidth: AssistStyle.edgeWidth
    property string assistState: "idle"
    property bool solid: false
    property color tailColor: AssistStyle.tailFor(assistState)
    property color bodyColor: AssistStyle.bodyFor(assistState)
    property color edgeColor: AssistStyle.edgeFor(assistState)

    readonly property real _cos: Math.cos(angle * Math.PI / 180)
    readonly property real _sin: Math.sin(angle * Math.PI / 180)
    // The item's extent along the flow direction, measured from its centre.
    readonly property real _half: (Math.abs(_cos) * width + Math.abs(_sin) * height) / 2
    readonly property real _edge: -_half + position * 2 * _half
    readonly property real _tail: Math.max(1, tailLength * 2 * _half)
    // A short run past the edge fades to nothing, so the edge stays crisp
    // instead of padding the lead colour across the rest of the item.
    readonly property real _cut: Math.max(1, Units.dp(1.5))
    readonly property real _span: _tail + _cut
    readonly property real _edgeAt: _tail / _span

    preferredRendererType: Shape.CurveRenderer
    Accessible.ignored: true

    ShapePath {
        strokeColor: "transparent"
        strokeWidth: 0
        fillRule: ShapePath.OddEvenFill
        fillGradient: LinearGradient {
            spread: ShapeGradient.PadSpread
            x1: root.width / 2 + root._cos * (root._edge - root._tail)
            y1: root.height / 2 + root._sin * (root._edge - root._tail)
            x2: root.width / 2 + root._cos * (root._edge + root._cut)
            y2: root.height / 2 + root._sin * (root._edge + root._cut)
            GradientStop { position: 0; color: AssistStyle.fade(root.tailColor, root.solid ? 1 : AssistStyle.tailOpacity) }
            GradientStop { position: root._edgeAt * (1 - AssistStyle.bodyStop); color: AssistStyle.fade(root.bodyColor, root.solid ? 1 : AssistStyle.bodyOpacity) }
            GradientStop { position: root._edgeAt * (1 - AssistStyle.edgeStop); color: root.edgeColor }
            GradientStop { position: root._edgeAt; color: root.edgeColor }
            GradientStop { position: 1; color: AssistStyle.fade(root.edgeColor, 0) }
        }
        PathRectangle {
            width: root.width
            height: root.height
            radius: Math.min(root.radius, root.width / 2, root.height / 2)
        }
        PathRectangle {
            x: root.outlineWidth
            y: root.outlineWidth
            width: root.outline ? Math.max(0, root.width - 2 * root.outlineWidth) : 0
            height: root.outline ? Math.max(0, root.height - 2 * root.outlineWidth) : 0
            radius: Math.max(0, Math.min(root.radius - root.outlineWidth, width / 2, height / 2))
        }
    }
}
