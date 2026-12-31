import QtQuick
import QtQuick.Controls
import "styles"
Button {
 id: root
 property bool tonal: false
 implicitWidth: Math.max(Units.dp(64),contentItem.implicitWidth+Spacing.space600)
 implicitHeight: Units.dp(52)
 font: Typography.label.large.font
 contentItem: Text { text: root.text; font: root.font; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: !root.enabled ? Qt.alpha(Theme.onSurface,StateLayer.disabledContent) : root.tonal ? Theme.onSecondaryContainer : Theme.onPrimary }
 background: Rectangle {
  radius: height/2
  color: !root.enabled ? Qt.alpha(Theme.onSurface,StateLayer.disabledContainer) : root.tonal ? Theme.secondaryContainer : Theme.primary
  Rectangle { anchors.fill:parent; radius:parent.radius; color:root.tonal ? Theme.onSecondaryContainer : Theme.onPrimary; opacity:StateLayer.opacityFor(root.enabled,root.down,root.visualFocus,root.hovered) }
  LoginFocusRing { targetRadius: parent.radius; shown: root.visualFocus }
 }
}
