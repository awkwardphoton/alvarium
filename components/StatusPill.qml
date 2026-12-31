import QtQuick
import ".."

// A compact status label with an optional icon and fully rounded ends.
// Keep status data and actions in the consuming component.
Chip {
    implicitHeight: Units.dp(24)
    iconSize: Units.dp(14)
    iconTextSpacing: Units.dp(6)
    font: Typography.title.small.font
    leftPadding: Units.dp(7)
    rightPadding: Units.dp(7)
    cornerRadius: height / 2
    backgroundColor: Theme.primary
    textColor: Theme.onPrimary
}
