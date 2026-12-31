import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

Controls.MenuItem {
    id: root
    // The Alvarium click, unless turned off in Settings.
    onClicked: SystemSounds.click()
    property string leadingIcon: ""
    property string trailingIcon: ""
    property string labelText: ""
    property string supportingText: ""
    property string trailingText: ""
    property string badgeText: ""
    readonly property bool baselineStyle: menu && "variant" in menu && menu.variant === "baseline"
    readonly property bool vibrant: menu && "vibrant" in menu && menu.vibrant
    readonly property color foreground: checked ? (vibrant ? Theme.onTertiary : Theme.onTertiaryContainer) : vibrant ? Theme.onTertiaryContainer : Theme.onSurface
    readonly property color secondaryForeground: checked || vibrant ? foreground : Theme.onSurfaceVariant
    readonly property var siblings: {
        if (!menu) return [root];
        const items = [];
        for (let i = 0; i < menu.count; ++i) { const item = menu.itemAt(i); if (item && item.visible) items.push(item); }
        return items;
    }
    readonly property int position: siblings.indexOf(root)
    readonly property bool firstInGroup: position <= 0 || "isMenuSeparator" in siblings[position - 1]
    readonly property bool lastInGroup: position < 0 || position === siblings.length - 1 || "isMenuSeparator" in siblings[position + 1]
    readonly property real topRadius: Units.dp(baselineStyle ? 0 : checked || firstInGroup ? 12 : 4)
    readonly property real bottomRadius: Units.dp(baselineStyle ? 0 : checked || lastInGroup ? 12 : 4)
    implicitHeight: Math.max(Units.dp(baselineStyle ? 48 : 44), contentItem.implicitHeight + Units.dp(16))
    implicitWidth: Units.dp(240)
    leftPadding: Units.dp(baselineStyle ? 12 : 16); rightPadding: leftPadding
    topPadding: Spacing.space100; bottomPadding: Spacing.space100
    font: baselineStyle ? Typography.body.large.font : Typography.label.large.font
    indicator: null
    arrow: null
    contentItem: RowLayout {
        spacing: Units.dp(12)
        opacity: root.enabled ? 1 : 0.38
        MaterialIcon { visible: !!root.leadingIcon || root.checkable; icon: root.leadingIcon || (root.checked ? "check" : ""); iconSize: Units.dp(root.baselineStyle ? 24 : 20); color: root.secondaryForeground }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            TypeText { Layout.fillWidth: true; visible: !!root.labelText; text: root.labelText; typescale: Typography.body.small; color: root.secondaryForeground; wrapMode: Text.Wrap }
            Text { Layout.fillWidth: true; text: root.text; font: root.font; color: root.foreground; wrapMode: Text.Wrap }
            TypeText { Layout.fillWidth: true; visible: !!root.supportingText; text: root.supportingText; typescale: Typography.body.small; color: root.secondaryForeground; wrapMode: Text.Wrap }
        }
        Badge { visible: !!root.badgeText; variant: "large"; text: root.badgeText; x: 0; y: 0 }
        TypeText { visible: !!root.trailingText; text: root.trailingText; typescale: Typography.label.large; color: root.secondaryForeground }
        MaterialIcon {
            visible: !!root.subMenu || !!root.trailingIcon || (root.checked && !!root.leadingIcon)
            icon: root.subMenu ? (root.mirrored ? "chevron_left" : "chevron_right") : root.trailingIcon || "check"
            iconSize: Units.dp(root.baselineStyle ? 24 : 20); color: root.secondaryForeground
        }
    }
    background: Rectangle {
        topLeftRadius: root.topRadius; topRightRadius: root.topRadius
        bottomLeftRadius: root.bottomRadius; bottomRightRadius: root.bottomRadius
        color: root.checked ? (root.vibrant ? Theme.tertiary : Theme.tertiaryContainer) : root.menu && "layout" in root.menu && root.menu.layout === "grouped" ? root.menu.containerColor : "transparent"
        Rectangle {
            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius; bottomRightRadius: parent.bottomRightRadius
            color: root.vibrant ? Theme.onTertiaryContainer : Theme.onSurface
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered || root.highlighted)
        }
        border.width: root.visualFocus ? Units.dp(3) : 0
        border.color: Theme.secondary
        Behavior on topLeftRadius {
            enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        Behavior on topRightRadius {
            enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        Behavior on bottomLeftRadius {
            enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        Behavior on bottomRightRadius {
            enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
    }
}
