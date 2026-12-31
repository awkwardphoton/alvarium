import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../.."
import "../../components" as UI

Button {
        id: button
        property string symbol: ""
        Layout.preferredWidth: Units.dp(32)
        Layout.minimumWidth: Units.dp(32)
        Layout.maximumWidth: Units.dp(32)
        Layout.preferredHeight: Units.dp(32)
        Layout.alignment: Qt.AlignVCenter
        padding: 0
        background: Rectangle {
            radius: height / 2
            color: button.checked ? Colors.primary : button.hovered || button.down ? Colors.surfaceContainerHighest : "transparent"
        }
        contentItem: UI.MaterialIcon {
            icon: button.symbol
            iconSize: Units.dp(20)
            color: button.checked ? Colors.onPrimary : Colors.onSurface
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        StyledToolTip { visible: button.hovered; text: button.Accessible.name }
    }
