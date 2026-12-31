pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."

Item {
    id: root
    property var actions: [] // [{text, symbol, enabled}]; Material recommends 2–6 related actions
    property string text: ""
    property string symbol: "add"
    property string accessibleName: text.length ? text : "Open actions"
    property string colorSet: "primary" // primary, secondary, tertiary
    property int size: 0 // ExtendedFab.Small / Medium / Large
    readonly property bool opened: popup.visible
    readonly property int count: Math.min(6, actions.length)
    readonly property color actionColor: colorSet === "secondary" ? Theme.secondaryContainer : colorSet === "tertiary" ? Theme.tertiaryContainer : Theme.primaryContainer
    readonly property color actionTextColor: colorSet === "secondary" ? Theme.onSecondaryContainer : colorSet === "tertiary" ? Theme.onTertiaryContainer : Theme.onPrimaryContainer
    readonly property color closeColor: colorSet === "secondary" ? Theme.secondary : colorSet === "tertiary" ? Theme.tertiary : Theme.primary
    readonly property color closeTextColor: colorSet === "secondary" ? Theme.onSecondary : colorSet === "tertiary" ? Theme.onTertiary : Theme.onPrimary
    signal triggered(int index, var action)
    implicitWidth: launcher.implicitWidth
    implicitHeight: launcher.implicitHeight
    function open() { if (enabled && count > 0) popup.open(); }
    function close() { popup.close(); }
    function capture(path) { popup.contentItem.grabToImage(result => result.saveToFile(path)); }
    function toggle() { if (opened) close(); else open(); }
    function focusAction(start, direction) {
        for (let step = 0; step < count; ++step) {
            const index = (start + step * direction + count * 2) % count;
            const button = entries.itemAt(index);
            if (button && button.enabled) { button.forceActiveFocus(Qt.TabFocusReason); return; }
        }
        closeButton.forceActiveFocus(Qt.TabFocusReason);
    }
    onEnabledChanged: if (!enabled) close()
    onActionsChanged: if (count === 0) close()
    ExtendedFab {
        id: launcher
        anchors.fill: parent
        size: root.size; text: root.text; symbol: root.symbol
        colorStyle: root.colorSet + "Container"
        opacity: popup.visible ? 0 : 1
        Accessible.name: root.accessibleName
        onClicked: root.toggle()
    }
    Controls.Popup {
        id: popup
        parent: Controls.Overlay.overlay
        popupType: Controls.Popup.Item
        property point anchorPoint: Qt.point(0, 0)
        onAboutToShow: anchorPoint = root.mapToItem(parent, root.LayoutMirroring.enabled ? 0 : root.width, 0)
        x: Math.max(Units.dp(16), Math.min(parent.width - width - Units.dp(16), root.LayoutMirroring.enabled ? anchorPoint.x : anchorPoint.x - width))
        y: Math.max(Units.dp(16), Math.min(parent.height - height - Units.dp(16), anchorPoint.y + Units.dp(56) - height))
        readonly property real naturalMenuWidth: {
            let result = Units.dp(56);
            for (let i = 0; i < entries.count; ++i) {
                const item = entries.itemAt(i);
                if (item) result = Math.max(result, item.implicitWidth);
            }
            return result;
        }
        width: Math.min(parent.width - Units.dp(32), naturalMenuWidth)
        height: Math.min(parent.height - Units.dp(32), menuColumn.implicitHeight)
        padding: 0
        modal: false; focus: true
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
        background: Item {}
        onOpened: root.focusAction(0, 1)
        onClosed: if (root.enabled && root.visible) launcher.forceActiveFocus(Qt.PopupFocusReason)
        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                NumberAnimation { target: menuScale; property:"xScale"; from:0.8; to:1; duration: Motion.duration(Motion.durationMedium2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
                NumberAnimation { target: menuScale; property:"yScale"; from:0.8; to:1; duration: Motion.duration(Motion.durationMedium2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedDecelerate }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property:"opacity"; to:0; duration: Motion.duration(Motion.durationShort2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
                NumberAnimation { target:menuScale; property:"xScale"; to:0.8; duration: Motion.duration(Motion.durationShort2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
                NumberAnimation { target:menuScale; property:"yScale"; to:0.8; duration: Motion.duration(Motion.durationShort2); easing.type:Easing.BezierSpline; easing.bezierCurve:Motion.easingEmphasizedAccelerate }
            }
        }
        contentItem: Flickable {
            contentWidth: width; contentHeight: menuColumn.implicitHeight
            clip: height < contentHeight
            boundsBehavior: Flickable.StopAtBounds
            transform: Scale { id: menuScale; origin.x: root.LayoutMirroring.enabled ? 0 : popup.width; origin.y: popup.height - Units.dp(56) }
            ColumnLayout {
                id: menuColumn
                width: parent.width
                spacing: Spacing.space50
                Repeater {
                    id: entries
                    model: root.count
                    delegate: Button {
                        id: actionButton
                        required property int index
                        readonly property var entryData: root.actions[index]
                        objectName: "fab-menu-action-" + index
                        Layout.alignment: root.LayoutMirroring.enabled ? Qt.AlignLeft : Qt.AlignRight
                        Layout.maximumWidth: popup.width
                        size: Button.Medium
                        buttonGroup: null
                        text: entryData.text || ""
                        symbol: entryData.symbol || entryData.icon || ""
                        enabled: entryData.enabled !== false
                        backgroundColor: root.actionColor
                        textColor: enabled ? root.actionTextColor : Qt.rgba(root.actionTextColor.r,root.actionTextColor.g,root.actionTextColor.b,0.38)
                        onClicked: { root.close(); root.triggered(index, entryData); }
                        Keys.onDownPressed: root.focusAction(index + 1, 1)
                        Keys.onUpPressed: root.focusAction(index - 1, -1)
                    }
                }
                ExtendedFab {
                    id: closeButton
                    objectName: "fab-menu-close"
                    Layout.alignment: root.LayoutMirroring.enabled ? Qt.AlignLeft : Qt.AlignRight
                    Layout.topMargin: Units.dp(4)
                    implicitWidth: Units.dp(56); implicitHeight: Units.dp(56)
                    cornerRadius: Units.dp(28)
                    symbol: "close"; text: ""
                    backgroundColor: root.closeColor; textColor: root.closeTextColor
                    Accessible.name: "Close actions"
                    onClicked: root.close()
                    Keys.onUpPressed: root.focusAction(root.count - 1, -1)
                    Keys.onDownPressed: root.focusAction(0, 1)
                }
            }
        }
    }
}
