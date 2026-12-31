import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

Controls.AbstractButton {
    id: root
    readonly property bool isListItem: true
    readonly property var list: parent && "listOwner" in parent ? parent.listOwner : null
    property string supportingText: ""
    property string overline: ""
    property string trailingText: ""
    property string leadingIcon: ""
    property bool containedLeadingIcon: false
    property string trailingIcon: ""
    property string avatarText: ""
    property url imageSource: ""
    property string mediaType: "image" // image, small-video, large-video
    property Component leading: null
    property Component content: null
    property Component trailing: null
    property color backgroundColor: Theme.surface
    property bool expandable: expandedContent !== null
    property bool expanded: false
    property Component expandedContent: null
    property bool dragged: false
    property bool swipeEnabled: false
    property real pressedStateOpacity: StateLayer.pressed
    signal swiped(string direction)
    property real expansionHeight: expanded ? expandedLoader.implicitHeight : 0
    property bool divider: false
    property alias selected: root.checked
    property int lines: supportingText.length > 0 ? (overline.length > 0 ? 3 : 2) : (overline.length > 0 ? 2 : 1)
    readonly property int itemIndex: list ? list.items.indexOf(root) : 0
    readonly property bool segmented: list && list.style === "segmented"
    readonly property bool firstItem: !list || itemIndex === 0
    readonly property bool lastItem: !list || itemIndex === list.items.length - 1
    readonly property real topCorner: checked || dragged || (list?.roundedEnds && firstItem) ? Units.dp(16) : segmented ? Units.dp(firstItem ? 16 : 4) : 0
    readonly property real bottomCorner: checked || dragged || (list?.roundedEnds && lastItem) ? Units.dp(16) : segmented ? Units.dp(lastItem ? 16 : 4) : 0
    property color labelColor: !enabled ? Theme.onSurface : checked ? Theme.onSecondaryContainer : Theme.onSurface
    property color detailColor: !enabled ? Theme.onSurface : checked ? Theme.onSecondaryContainer : Theme.onSurfaceVariant
    readonly property color containerColor: checked ? (enabled ? Theme.secondaryContainer : Theme.onSurface) : root.backgroundColor
    width: parent ? parent.width : implicitWidth
    implicitWidth: contentRow.implicitWidth + leftPadding + rightPadding
    implicitHeight: Math.max(Units.dp(lines >= 3 ? 88 : lines === 2 ? 72 : 56), contentRow.implicitHeight + topPadding + bottomPadding)
    leftPadding: Spacing.space200
    rightPadding: Spacing.space300
    topPadding: Spacing.space125
    bottomPadding: Spacing.space125 + expansionHeight
    hoverEnabled: true
    checkable: list && ["single-select", "multi-select"].includes(list.selectionMode)
    // Only rows that do something click.
    onClicked: { if (expandable || list) SystemSounds.click(); if (expandable) expanded = !expanded; if (list) list.activate(root); }
    Accessible.name: text
    Accessible.description: supportingText

    DragHandler {
        id: swipe; target:null; enabled:root.swipeEnabled; yAxis.enabled:false
        property real gestureDistance:0
        onActiveTranslationChanged:if(active)gestureDistance=activeTranslation.x
        onActiveChanged: { if(active)gestureDistance=0;else if(Math.abs(gestureDistance)>Units.dp(64))root.swiped(gestureDistance>0?"right":"left"); }
    }
    Loader {
        id:expandedLoader
        x:root.leftPadding; y:root.height-root.expansionHeight-Units.dp(10)
        width:root.availableWidth; height:root.expansionHeight
        visible:root.expanded; sourceComponent:root.expandedContent
    }
    Behavior on expansionHeight {
        enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate } }
    background: Item {
        Rectangle {
            anchors.fill: parent
            color: root.containerColor
            opacity: !root.enabled && root.checked ? StateLayer.disabledContent : 1
            topLeftRadius: root.topCorner
            topRightRadius: root.topCorner
            bottomLeftRadius: root.bottomCorner
            bottomRightRadius: root.bottomCorner
            Behavior on topLeftRadius {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            Behavior on topRightRadius {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            Behavior on bottomLeftRadius {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            Behavior on bottomRightRadius {
                enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            Rectangle {
                anchors.fill: parent
                topLeftRadius: parent.topLeftRadius
                topRightRadius: parent.topRightRadius
                bottomLeftRadius: parent.bottomLeftRadius
                bottomRightRadius: parent.bottomRightRadius
                color: Theme.onSurface
                opacity: !root.enabled ? 0.10 : swipe.active || root.dragged ? StateLayer.dragged : root.down ? root.pressedStateOpacity : root.visualFocus ? StateLayer.focused : root.hovered ? StateLayer.hovered : 0
                Behavior on opacity {
                    enabled: !Motion.reducedMotion; NumberAnimation { duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: Units.dp(3)
            visible: root.visualFocus
            color: "transparent"
            border.color: Theme.secondary
            border.width: Units.dp(3)
            topLeftRadius: Math.max(0, root.topCorner - Units.dp(3))
            topRightRadius: topLeftRadius
            bottomLeftRadius: Math.max(0, root.bottomCorner - Units.dp(3))
            bottomRightRadius: bottomLeftRadius
        }
        Rectangle {
            visible: root.divider
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Units.dp(16)
            anchors.rightMargin: Units.dp(16)
            height: Units.dp(1)
            color: Theme.outlineVariant
        }
    }
    contentItem: RowLayout {
        id: contentRow
        spacing: Units.dp(12)
        LayoutMirroring.enabled: root.mirrored
        LayoutMirroring.childrenInherit: true
        Loader {
            visible: root.leading !== null
            sourceComponent: root.leading
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
        }
        MaterialIcon {
            visible: root.leading === null && root.leadingIcon.length > 0 && !root.containedLeadingIcon
            icon: root.leadingIcon
            iconSize: Units.dp(20)
            color: root.detailColor
            opacity: root.enabled ? 1 : StateLayer.disabledContent
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
        }
        Rectangle {
            visible: root.leading === null && root.containedLeadingIcon && root.leadingIcon.length > 0
            implicitWidth: Units.dp(40); implicitHeight: Units.dp(40)
            radius: Units.md.sys.shape.corner.medium
            color: Theme.onPrimary
            opacity: root.enabled ? 1 : StateLayer.disabledContent
            Layout.alignment: Qt.AlignVCenter
            MaterialIcon { anchors.centerIn: parent; icon: root.leadingIcon; iconSize: Units.dp(24); color: Theme.primaryContainer }
        }
        Rectangle {
            visible: root.leading === null && root.avatarText.length > 0
            implicitWidth: Units.dp(40)
            implicitHeight: width
            radius: width / 2
            color: Theme.primaryContainer
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
            opacity: root.enabled ? 1 : StateLayer.disabledContent
            TypeText { anchors.centerIn: parent; text: root.avatarText; typescale: Typography.title.medium; color: Theme.onPrimaryContainer }
        }
        Image {
            visible: root.leading === null && root.imageSource.toString().length > 0
            source: root.imageSource
            Layout.preferredWidth: Units.dp(root.mediaType === "large-video" ? 114 : root.mediaType === "small-video" ? 100 : 56)
            Layout.preferredHeight: Units.dp(root.mediaType === "large-video" ? 64 : 56)
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
            fillMode: Image.PreserveAspectCrop
            opacity: root.enabled ? 1 : StateLayer.disabledContent
        }
        Loader { visible: root.content !== null; sourceComponent: root.content; Layout.fillWidth: true }
        ColumnLayout {
            visible: root.content === null
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
            spacing: 0
            opacity: root.enabled ? 1 : StateLayer.disabledContent
            TypeText { visible: root.overline.length > 0; Layout.fillWidth: true; text: root.overline; typescale: Typography.label.small; color: root.detailColor; elide: Text.ElideRight }
            TypeText { Layout.fillWidth: true; text: root.text; typescale: Typography.body.large; color: root.labelColor; wrapMode: Text.WordWrap }
            TypeText { visible: root.supportingText.length > 0; Layout.fillWidth: true; text: root.supportingText; typescale: Typography.body.medium; color: root.detailColor; wrapMode: Text.WordWrap }
        }
        TypeText {
            visible: root.trailing === null && root.trailingText.length > 0
            text: root.trailingText
            typescale: Typography.label.small
            color: root.detailColor
            opacity: root.enabled ? 1 : StateLayer.disabledContent
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
        }
        MaterialIcon {
            visible: root.trailing === null && root.trailingIcon.length > 0
            icon: root.trailingIcon
            iconSize: Units.dp(20)
            color: root.detailColor
            opacity: root.enabled ? 1 : StateLayer.disabledContent
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
        }
        Loader {
            visible: root.trailing !== null
            sourceComponent: root.trailing
            Layout.alignment: root.lines >= 3 ? Qt.AlignTop : Qt.AlignVCenter
        }
    }
}
