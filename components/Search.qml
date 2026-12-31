pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import ".."
import "../modules/bar" as Bar

Item {
    id: root
    property bool compact: false
    readonly property real barHeight: Units.dp(compact ? 48 : 56)
    property bool inlineSearch: false
    readonly property bool editing: inlineSearch ? barInput.activeFocus : expanded
    signal dismissRequested()
    property string text: ""
    property bool busy: false
    property string statusText: ""
    property string placeholderText: "Search"
    // contained (expressive) or divided (baseline).
    property string style: "contained"
    // auto uses a full-screen view on compact windows.
    property string layout: "auto"
    property string leadingIcon: "search"
    property var actions: [] // [{icon, name}]
    property url avatarSource: ""
    property var suggestions: [] // Strings or {text, supportingText, icon, value}.
    property bool filterSuggestions: true
    property bool containedResultIcons: false
    property Component resultsContent: null
    readonly property bool expanded: searchView.opened
    readonly property bool fullScreen: layout === "fullScreen" || (layout === "auto" && overlay && overlay.width < Units.dp(600))
    readonly property var overlay: Controls.Overlay.overlay
    readonly property var matchingSuggestions: suggestions.filter(item => !filterSuggestions || !text || String(typeof item === "string" ? item : item.text).toLowerCase().includes(text.toLowerCase()))
    signal searchRequested(string query)
    signal resultActivated(var result)
    signal actionTriggered(int index)
    signal avatarClicked()
    implicitWidth: Units.dp(360)
    implicitHeight: barHeight
    opacity: enabled ? 1 : Theme.disabledOpacity
    onEnabledChanged: if (!enabled) close()
    function open() { if (!enabled) return; if (inlineSearch) barInput.forceActiveFocus(); else if (overlay) searchView.open(); }
    function close() { searchView.close(); }
    function captureView(path) { searchView.contentItem.grabToImage(result => result.saveToFile(path)); }
    function clear() { text = ""; }
    function submit() {
        if (!inlineSearch && results.currentIndex >= 0) activate(results.currentIndex);
        else searchRequested(text);
    }
    function activate(index) {
        const item = matchingSuggestions[index];
        if (item === undefined) return;
        text = typeof item === "string" ? item : item.text;
        resultActivated(item); close();
    }
    Controls.AbstractButton {
        id: bar
        anchors.fill: parent
        hoverEnabled: true
        Accessible.name: root.placeholderText
        Accessible.description: "Open search"
        onClicked: root.open()
        background: Rectangle {
            radius: height / 2
            color: Theme.surfaceContainerHigh
            Rectangle { anchors.fill: parent; radius: parent.radius; color: Theme.onSurface; opacity: StateLayer.opacityFor(bar.enabled, bar.down, bar.visualFocus, bar.hovered) }
            FocusRing { targetRadius: parent.radius; shown: bar.visualFocus }
        }
        contentItem: RowLayout {
            spacing: Spacing.space50
            MaterialIcon { Layout.leftMargin: Units.dp(16); Layout.preferredWidth: Units.dp(48); icon: root.leadingIcon; iconSize: Units.dp(24); color: Theme.onSurfaceVariant; horizontalAlignment: Text.AlignHCenter }
            Controls.TextField {
                id: barInput
                objectName: "searchBarInput"
                Layout.fillWidth: true; Layout.fillHeight: true
                text: root.text; placeholderText: root.placeholderText
                readOnly: root.fullScreen && !root.inlineSearch
                activeFocusOnPress: !readOnly
                activeFocusOnTab: !readOnly
                font: Typography.body.large.font
                color: Theme.onSurface; placeholderTextColor: Theme.onSurfaceVariant
                selectionColor: Theme.primary; selectedTextColor: Theme.onPrimary
                background: null; padding: 0
                Accessible.name: root.placeholderText
                onTextEdited: { root.text = text; results.currentIndex = -1; if (!root.inlineSearch && !root.expanded) root.open(); }
                onActiveFocusChanged: if (activeFocus && !root.inlineSearch && !root.fullScreen && !searchView.visible) root.open()
                onAccepted: { if (readOnly) root.open(); else root.submit(); }
                Keys.onDownPressed: { if (!root.inlineSearch) { root.open(); results.currentIndex = Math.min(root.matchingSuggestions.length - 1, results.currentIndex + 1); } }
                Keys.onUpPressed: if (!root.inlineSearch) results.currentIndex = Math.max(-1, results.currentIndex - 1)
                Keys.onEscapePressed: { if (root.inlineSearch) root.dismissRequested(); else root.close(); }
                TapHandler { enabled: !root.inlineSearch; onTapped: { if (!searchView.visible) root.open(); else if (!root.fullScreen) barInput.forceActiveFocus(); } }
            }
            AppBarIconButton {
                visible: !!root.text && (root.inlineSearch || !root.fullScreen)
                symbol: "close"; accessibleName: "Clear search"
                onClicked: { root.clear(); if (root.inlineSearch) barInput.forceActiveFocus(); else root.open(); }
            }
            Repeater {
                model: root.actions
                delegate: AppBarIconButton {
                    required property var modelData
                    required property int index
                    symbol: modelData.icon; accessibleName: modelData.name || modelData.icon
                    onClicked: root.actionTriggered(index)
                }
            }
            Controls.AbstractButton {
                visible: !!root.avatarSource
                Layout.preferredWidth: Units.dp(48); Layout.preferredHeight: Units.dp(48)
                Accessible.name: "Account"; onClicked: root.avatarClicked()
                contentItem: Item { Image { anchors.centerIn: parent; width: Units.dp(30); height: width; source: root.avatarSource; fillMode: Image.PreserveAspectFit } }
            }
            Item { Layout.preferredWidth: Units.dp(root.actions.length || root.avatarSource ? 8 : 24) }
        }
    }
    Controls.Popup {
        id: searchView
        objectName: "searchResults"
        parent: root.overlay
        popupType: Controls.Popup.Item
        property point anchorPosition: Qt.point(0, 0)
        // Layouts and scrolling can move the bar without invalidating mapToItem().
        // Resolve the current bottom edge each time the view is opened.
        onAboutToShow: anchorPosition = root.mapToItem(root.overlay, 0, root.height)
        readonly property real dockTop: anchorPosition.y + Units.dp(2)
        readonly property real availableBelow: parent ? Math.max(0, parent.height - dockTop - Units.dp(12)) : Units.dp(480)
        x: root.fullScreen ? 0 : Math.max(Units.dp(12), Math.min(anchorPosition.x, parent ? parent.width - width - Units.dp(12) : 0))
        y: root.fullScreen ? 0 : dockTop
        width: root.fullScreen ? (parent ? parent.width : root.width) : root.width
        height: root.fullScreen ? (parent ? parent.height : Units.dp(480)) : Math.min(availableBelow, parent ? parent.height * 2 / 3 : Units.dp(480), Math.max(Units.dp(240), Units.dp(16) + results.implicitHeight))
        padding: 0
        modal: root.fullScreen
        focus: root.fullScreen
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutside
        onOpened: { results.currentIndex = -1; if (root.fullScreen) input.forceActiveFocus(); else barInput.forceActiveFocus(); }
        onClosed: bar.forceActiveFocus()
        background: Rectangle { radius: root.fullScreen ? 0 : Units.dp(28); color: root.fullScreen ? Theme.surfaceContainerLow : Theme.surfaceContainerHigh
            Bar.SurfaceElevation {anchors.fill:parent;z:-1;radius:parent.radius;level:ElevationStyle.floatingSurfaceLevel;visible:!root.fullScreen}
        }
        enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort3); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedDecelerate } }
        exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Motion.duration(Motion.durationShort2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingEmphasizedAccelerate } }
        contentItem: ColumnLayout {
            spacing: root.style === "contained" ? Units.dp(8) : 0
            Rectangle {
                visible: root.fullScreen
                Layout.fillWidth: true; Layout.preferredHeight: root.barHeight
                Layout.margins: root.style === "contained" ? Units.dp(16) : 0
                radius: root.style === "contained" ? height / 2 : 0
                color: Theme.surfaceContainerHigh
                RowLayout {
                    anchors.fill: parent; spacing: Spacing.space50
                    AppBarIconButton { symbol: "arrow_back"; accessibleName: "Close search"; onClicked: root.close() }
                    Controls.TextField {
                        id: input
                        Layout.fillWidth: true
                        text: root.text
                        placeholderText: root.placeholderText
                        font: Typography.body.large.font
                        color: Theme.onSurface; placeholderTextColor: Theme.onSurfaceVariant
                        selectionColor: Theme.primary; selectedTextColor: Theme.onPrimary
                        background: null; padding: 0
                        Accessible.name: root.placeholderText
                        onTextEdited: { root.text = text; results.currentIndex = -1; }
                        Keys.onDownPressed: results.currentIndex = Math.min(root.matchingSuggestions.length - 1, results.currentIndex + 1)
                        Keys.onUpPressed: results.currentIndex = Math.max(-1, results.currentIndex - 1)
                        onAccepted: root.submit()
                    }
                    AppBarIconButton { visible: !!root.text; symbol: "close"; accessibleName: "Clear search"; onClicked: { root.clear(); input.forceActiveFocus(); } }
                    Item { Layout.preferredWidth: Units.dp(8) }
                }
            }
            Rectangle { visible: root.fullScreen && root.style === "divided"; Layout.fillWidth: true; implicitHeight: Units.dp(1); color: Theme.outlineVariant }
            LoadingIndicator {
                objectName: "searchLoadingIndicator"
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Units.dp(12)
                visible: root.busy
                running: root.busy && searchView.visible
                Accessible.name: "Searching"
            }
            TypeText {
                visible: !!root.statusText
                Layout.fillWidth: true; Layout.leftMargin: Units.dp(16); Layout.rightMargin: Units.dp(16); Layout.topMargin: Units.dp(12)
                text: root.statusText; typescale: Typography.body.small; color: Theme.onSurfaceVariant; wrapMode: Text.Wrap
            }
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.leftMargin: Units.dp(8); Layout.rightMargin: Units.dp(8); Layout.bottomMargin: Units.dp(8)
                Loader { anchors.fill: parent; active: !!root.resultsContent; sourceComponent: root.resultsContent }
                ListView {
                    id: results
                    anchors.fill: parent; visible: !root.resultsContent
                    implicitHeight: contentHeight
                    clip: true; model: root.matchingSuggestions
                    currentIndex: -1
                    onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
                    delegate: ListItem {
                        required property var modelData
                        required property int index
                        width: results.width
                        backgroundColor: "transparent"
                        text: typeof modelData === "string" ? modelData : modelData.text
                        supportingText: typeof modelData === "string" ? "" : modelData.supportingText || ""
                        containedLeadingIcon: root.containedResultIcons
                        leadingIcon: typeof modelData === "string" ? "search" : modelData.icon || "search"
                        checked: results.currentIndex === index
                        onClicked: root.activate(index)
                    }
                    ScrollBar { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; flickable: results }
                }
            }
        }
    }
}
