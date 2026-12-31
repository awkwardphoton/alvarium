import ".."
import QtQuick

Text {
    // Unlike a font value, a Text item can also apply the type token's line height.
    property var typescale: Typography.body.medium

    font: typescale.font
    lineHeightMode: Text.FixedHeight
    lineHeight: typescale.lineHeightPixels
    color: Theme.onSurface
    horizontalAlignment: Qt.application.layoutDirection === Qt.RightToLeft ? Text.AlignRight : Text.AlignLeft
}
