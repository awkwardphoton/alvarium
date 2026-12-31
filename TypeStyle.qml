import QtQuick

QtObject {
    property string family: Typography.plainFamily
    property int weight: 400
    property int wght: weight
    property real pointSize: 14 // Compatibility: nominal Material size, not Qt point units.
    readonly property real pixelSize: Units.sp(pointSize)
    property real tracking: 0
    property real lineHeight: 20 // Nominal sp, before font/density/language scaling.
    readonly property real lineHeightPixels: Units.sp(lineHeight) * Typography.languageHeightScale
    property real grad: 0
    property real width: 100
    property real rond: 0
    property real opsz: pointSize
    property real crsv: 0
    property real slnt: 0
    property real fill: 0
    property real hexp: 0
    readonly property font font: Qt.font({
        "family": family,
        "weight": weight,
        "pixelSize": pixelSize,
        "letterSpacing": Units.sp(tracking),
        "variableAxes": {
            "wght": wght,
            "GRAD": grad,
            "wdth": width,
            "ROND": rond,
            "opsz": opsz,
            "CRSV": crsv,
            "slnt": slnt,
            "FILL": fill,
            "HEXP": hexp
        }
    })
}
