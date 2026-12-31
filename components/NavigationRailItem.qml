import QtQuick
import QtQuick.Controls as Controls
import ".."
import "../modules/bar" as Bar

Controls.AbstractButton {
    id: root
    // The Alvarium click, unless turned off in Settings.
    onClicked: SystemSounds.click()
    property string symbol: ""
    property string orientation: "vertical"
    property string labelVisibility: "always" // always, selected, none
    property bool showBadge: false
    property string badgeText: ""
    property int badgeCount: -1
    readonly property bool horizontal: orientation === "horizontal"
    readonly property bool rtl: Qt.application.layoutDirection === Qt.RightToLeft
    readonly property bool hasLabel: text.length > 0 && labelVisibility !== "none"
    property real labelProgress: hasLabel && (labelVisibility === "always" || checked) ? 1 : 0
    property real selectionProgress: checked ? 1 : 0
    readonly property real indicatorWidth: horizontal
        ? Math.min(Math.max(0, width - Units.dp(32)), Units.dp(56) + (hasLabel ? caption.implicitWidth + Units.dp(8) : 0))
        : Units.dp(56)
    readonly property real indicatorHeight: horizontal || !hasLabel ? Units.dp(56) : Units.dp(32)
    readonly property real indicatorX: horizontal ? (rtl ? width - Units.dp(16) - indicatorWidth : Units.dp(16)) : (width - indicatorWidth) / 2
    implicitWidth: Units.dp(horizontal ? 220 : 96)
    implicitHeight: horizontal ? Math.max(Units.dp(56), caption.implicitHeight + Units.dp(24))
        : Math.max(Units.dp(56), Units.dp(36) + (hasLabel ? caption.implicitHeight + Units.dp(12) : 0))
    hoverEnabled: true
    activeFocusOnTab: enabled
    Accessible.role: Accessible.PageTab
    Accessible.name: text
    Accessible.description: showBadge ? (badgeCount >= 0 ? String(badgeCount) : badgeText || "New notification") : ""
    Accessible.selected: checked
    opacity: enabled ? 1 : StateLayer.disabledContent
    padding: 0
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Behavior on selectionProgress {
        enabled: !Motion.reducedMotion
        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
    }
    Behavior on labelProgress {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
    }
    background: Item {
        Rectangle {
            objectName: "selectionIndicator"
            x: root.indicatorX + root.indicatorWidth * (1 - Math.max(0, root.selectionProgress)) / 2
            y: root.horizontal || !root.hasLabel ? (parent.height - height) / 2 : iconBox.y - Units.dp(4)
            width: root.indicatorWidth * Math.max(0, root.selectionProgress)
            height: root.indicatorHeight
            radius: height / 2
            color: Theme.secondaryContainer
            opacity: root.checked ? 1 : 0
            Behavior on opacity {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
        Rectangle {
            id: stateLayer
            x: root.indicatorX
            y: root.horizontal || !root.hasLabel ? (parent.height - height) / 2 : iconBox.y - Units.dp(4)
            width: root.indicatorWidth; height: root.indicatorHeight
            radius: height / 2
            color: Theme.onSecondaryContainer
            opacity: StateLayer.opacityFor(root.enabled, root.down, root.visualFocus, root.hovered)
            Behavior on opacity {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
        FocusRing { anchors.fill: stateLayer; targetRadius: stateLayer.radius; shown: root.visualFocus }
    }
    contentItem: Item {
        Item {
            id: iconBox
            width: Units.dp(24); height: width
            x: root.horizontal ? (root.rtl ? parent.width - Units.dp(32) - width : Units.dp(32)) : (parent.width - width) / 2
            y: (parent.height - height) / 2 - (root.horizontal ? 0 : (caption.implicitHeight + Units.dp(4)) / 2 * root.labelProgress)
            MaterialIcon {
                anchors.fill: parent
                icon: root.symbol
                iconSize: Units.dp(24)
                fill: root.checked ? 1 : 0
                color: root.checked ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                Behavior on color {
                    enabled: !Motion.reducedMotion; ColorAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            }
            Badge {
                target: iconBox
                visible: root.showBadge
                variant: root.badgeText.length > 0 || root.badgeCount >= 0 ? "large" : "small"
                text: root.badgeText
                count: root.badgeCount
            }
        }
        TypeText {
            id: caption
            x: root.horizontal ? (root.rtl ? Units.dp(32) : iconBox.x + iconBox.width + Units.dp(8)) : Units.dp(4)
            y: root.horizontal ? (parent.height - height) / 2 : iconBox.y + iconBox.height + Units.dp(4)
            width: root.horizontal ? Math.max(0, parent.width - Units.dp(96)) : parent.width - Units.dp(8)
            text: root.text
            typescale: root.horizontal ? Typography.label.large : Typography.label.medium
            color: root.checked ? (root.horizontal ? Theme.onSecondaryContainer : Theme.secondary) : Theme.onSurfaceVariant
            horizontalAlignment: root.horizontal ? (root.rtl ? Text.AlignRight : Text.AlignLeft) : Text.AlignHCenter
            wrapMode: Text.Wrap
            opacity: root.labelProgress
            visible: root.hasLabel
        }
    }
    Bar.StyledToolTip { visible: root.hovered && (!root.hasLabel || root.labelProgress < 0.5); text: root.text }
}
