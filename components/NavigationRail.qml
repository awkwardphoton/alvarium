pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

FocusScope {
    id: root
    // Destinations: {text, icon, enabled?, showBadge?, badgeText?, badgeCount?}.
    property var destinations: []
    property int currentIndex: 0
    property string variant: "collapsed" // collapsed, expanded
    readonly property bool expanded: variant === "expanded"
    property real expandedWidth: Units.dp(280)
    property bool hideWhenCollapsed: false
    property bool showMenu: false
    property real topPadding: Units.dp(44)
    property real bottomPadding: Spacing.space100
    property string labelVisibility: "always" // always, selected, none
    property string alignment: "top" // top, center, bottom
    property color containerColor: Theme.surfaceContainer
    property Component header: null
    property Component footer: null
    property real itemSpacing: Units.dp(4)
    property real headerSpacing: Units.dp(40)
    readonly property int count: entries.count
    readonly property real availableHeight: Math.max(0, height - topPadding - bottomPadding
        - (topContent.height > 0 ? topContent.height + headerSpacing : 0)
        - (footerLoader.active ? footerLoader.height + Units.dp(8) : 0))
    signal activated(int index, var destination)
    implicitWidth: expanded ? Math.max(Units.dp(220), Math.min(Units.dp(360), expandedWidth)) : Units.dp(96)
    visible: expanded || !hideWhenCollapsed
    Behavior on implicitWidth {
        enabled: !Motion.reducedMotion
        NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate }
    }
    implicitHeight: items.implicitHeight + topPadding + bottomPadding
        + (topContent.height > 0 ? topContent.height + headerSpacing : 0)
        + (footerLoader.active ? footerLoader.implicitHeight + Units.dp(8) : 0)
    Layout.fillHeight: true
    Accessible.role: Accessible.Pane
    Accessible.name: "Primary navigation"

    function activate(index) {
        if (index < 0 || index >= destinations.length || destinations[index].enabled === false) return;
        currentIndex = index;
        activated(index, destinations[index]);
    }
    function moveFocus(start, direction) {
        for (let offset = 0; offset < entries.count; ++offset) {
            const index = (start + offset * direction + entries.count) % entries.count;
            const item = entries.itemAt(index);
            if (item && item.enabled) { item.forceActiveFocus(Qt.TabFocusReason); return; }
        }
    }
    Rectangle { anchors.fill: parent; color: root.containerColor }
    Column {
        id: topContent
        anchors.top: parent.top; anchors.topMargin: root.topPadding
        width: parent.width
        spacing: Spacing.space100
        AppBarIconButton {
            visible: root.showMenu
            x: root.expanded ? (Qt.application.layoutDirection === Qt.RightToLeft ? parent.width - width - Units.dp(16) : Units.dp(16)) : (parent.width - width) / 2
            symbol: root.expanded ? "menu_open" : "menu"
            accessibleName: root.expanded ? "Collapse navigation" : "Expand navigation"
            onClicked: root.variant = root.expanded ? "collapsed" : "expanded"
        }
        Loader {
            id: headerLoader
            x: root.expanded ? (Qt.application.layoutDirection === Qt.RightToLeft ? parent.width - width - Units.dp(16) : Units.dp(16)) : (parent.width - width) / 2
            active: root.header !== null
            sourceComponent: root.header
        }
    }
    Flickable {
        id: viewport
        anchors.left: parent.left; anchors.right: parent.right
        y: root.topPadding + (topContent.height > 0 ? topContent.height + root.headerSpacing : 0)
        height: root.availableHeight
        contentWidth: width
        contentHeight: Math.max(height, items.implicitHeight)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: items
            width: parent.width
            spacing: root.itemSpacing
            y: root.alignment === "center" ? Math.max(0, (viewport.height - implicitHeight) / 2)
                : root.alignment === "bottom" ? Math.max(0, viewport.height - implicitHeight) : 0
            Repeater {
                id: entries
                model: root.destinations
                delegate: NavigationRailItem {
                    id: destination
                    required property var modelData
                    required property int index
                    width: items.width
                    text: modelData.text || ""
                    symbol: modelData.icon || ""
                    enabled: modelData.enabled !== false
                    checked: root.currentIndex === index
                    orientation: root.expanded ? "horizontal" : "vertical"
                    labelVisibility: root.expanded ? "always" : root.labelVisibility
                    showBadge: modelData.showBadge === true || (modelData.badgeCount !== undefined && modelData.badgeCount >= 0) || !!modelData.badgeText
                    badgeText: modelData.badgeText || ""
                    badgeCount: modelData.badgeCount === undefined ? -1 : modelData.badgeCount
                    onClicked: root.activate(index)
                    onActiveFocusChanged: if (activeFocus) {
                        const top = y + items.y;
                        if (top < viewport.contentY) viewport.contentY = top;
                        else if (top + height > viewport.contentY + viewport.height)
                            viewport.contentY = top + height - viewport.height;
                    }
                    Keys.onUpPressed: root.moveFocus(index - 1, -1)
                    Keys.onDownPressed: root.moveFocus(index + 1, 1)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Home) { root.moveFocus(0, 1); event.accepted = true; }
                        else if (event.key === Qt.Key_End) { root.moveFocus(entries.count - 1, -1); event.accepted = true; }
                    }
                }
            }
        }
    }
    Loader {
        id: footerLoader
        anchors.bottom: parent.bottom; anchors.bottomMargin: root.bottomPadding
        anchors.horizontalCenter: parent.horizontalCenter
        active: root.footer !== null
        sourceComponent: root.footer
    }
}
