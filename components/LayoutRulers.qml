pragma ComponentBehavior: Bound
import QtQuick
import ".."
import "." as UI

Item {
    id:root
    property real margin:UI.LayoutTokens.margin(width)
    property real titleRuler:Units.dp(64)
    property var contentRulers:[margin,margin+Spacing.space300]
    property color rulerColor:Theme.primary
    enabled:false
    Accessible.ignored:true
    Repeater {
        model:root.contentRulers
        delegate:Rectangle {
            required property real modelData
            x:modelData;width:Units.dp(1);height:root.height;color:root.rulerColor;opacity:0.35
        }
    }
    Rectangle { x:root.width-root.margin;width:Units.dp(1);height:root.height;color:root.rulerColor;opacity:0.35 }
    Rectangle { y:root.titleRuler;width:root.width;height:Units.dp(1);color:root.rulerColor;opacity:0.35 }
}
