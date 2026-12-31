import QtQuick
import QtQuick.Controls
import "styles"
// Icon-only button: standard (transparent) or tonal. Uses the bundled symbol font.
AbstractButton {
 id: root
 property string symbol: ""
 property string fontFamily: ""
 property bool tonal: false
 implicitWidth: Units.dp(48)
 implicitHeight: Units.dp(48)
 hoverEnabled: true
 ToolTip.visible: hovered && Accessible.name.length > 0
 ToolTip.text: Accessible.name
 ToolTip.delay: 600
 readonly property color iconColor: !enabled ? Qt.alpha(Theme.onSurface,StateLayer.disabledContent) : tonal ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
 contentItem: Text { text: root.symbol; font.family: root.fontFamily; font.pixelSize: Units.dp(24); color: root.iconColor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
 background: Rectangle {
  radius: height/2
  color: root.tonal ? (root.enabled ? Theme.secondaryContainer : Qt.alpha(Theme.onSurface,StateLayer.disabledContainer)) : "transparent"
  Rectangle { anchors.fill:parent; radius:parent.radius; color:root.iconColor; opacity:StateLayer.opacityFor(root.enabled,root.down,root.visualFocus,root.hovered) }
  LoginFocusRing { targetRadius: parent.radius; shown: root.visualFocus }
 }
}
