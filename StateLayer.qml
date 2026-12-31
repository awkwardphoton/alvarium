import QtQuick
import "DesignTokens.js" as Shared
pragma Singleton

QtObject {
    readonly property real hovered: Shared.tokens.state.hovered
    readonly property real focused: Shared.tokens.state.focused
    readonly property real pressed: Shared.tokens.state.pressed
    readonly property real dragged: Shared.tokens.state.dragged
    readonly property real disabledContent: Shared.tokens.state.disabledContent
    readonly property real disabledContainer: Shared.tokens.state.disabledContainer

    function opacityFor(enabled, down, focus, hover) {
        return !enabled ? 0 : down ? pressed : focus ? focused : hover ? hovered : 0;
    }

}
