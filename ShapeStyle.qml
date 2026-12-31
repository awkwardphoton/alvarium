pragma Singleton
import QtQuick
QtObject {
    // Per-corner presets, including direction-aware start/end shapes.
    function corners(name, width, height, rtl = Qt.application.layoutDirection === Qt.RightToLeft) {
        const scale = Units.md.sys.shape.corner;
        const amount = name === "full" ? Units.fullRadius(width, height)
            : name === "extraLargeTop" ? scale.extraLarge
            : name === "extraSmallTop" ? scale.extraSmall
            : ["largeTop", "largeStart", "largeEnd"].includes(name) ? scale.large
            : scale[name] !== undefined && typeof scale[name] === "number" ? scale[name] : 0;
        let result = {topLeft:amount, topRight:amount, bottomLeft:amount, bottomRight:amount};
        if (name.endsWith("Top")) { result.bottomLeft = 0; result.bottomRight = 0; }
        if (name === "largeStart" || name === "largeEnd") {
            const left = (name === "largeStart") !== rtl;
            if (left) { result.topRight = 0; result.bottomRight = 0; }
            else { result.topLeft = 0; result.bottomLeft = 0; }
        }
        return result;
    }
    function inset(corners, padding) {
        return {topLeft:Units.nestedRadius(corners.topLeft,padding), topRight:Units.nestedRadius(corners.topRight,padding),
            bottomLeft:Units.nestedRadius(corners.bottomLeft,padding), bottomRight:Units.nestedRadius(corners.bottomRight,padding)};
    }
}
