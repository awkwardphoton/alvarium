import QtQuick
import QtQuick.Layouts
import ".."
import "." as UI

GridLayout {
    id:root
    property real minimumItemWidth:Units.dp(240)
    property real itemSpacing:Spacing.space300
    property bool mirrored:Qt.application.layoutDirection===Qt.RightToLeft
    columns:UI.LayoutTokens.feedColumns(width,minimumItemWidth,itemSpacing)
    columnSpacing:itemSpacing
    rowSpacing:itemSpacing
    layoutDirection:mirrored?Qt.RightToLeft:Qt.LeftToRight
    // Children/delegates set Layout.fillWidth. Source order remains reading order.
}
