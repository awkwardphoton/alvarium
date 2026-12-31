import QtQuick
import QtQuick.Layouts
import QtCore
import ".."
import "." as UI

FocusScope {
    id: root
    property Component listPane: null
    property Component detailPane: null
    property alias listContent: listHost.data
    property alias detailContent: detailHost.data
    property real listPaneWidth: LayoutTokens.listPaneWidth
    property real minimumDetailWidth: LayoutTokens.minimumDetailWidth
    property real paneSpacing: LayoutTokens.paneSpacing
    property real contentMargin: LayoutTokens.margin(width)
    property bool resizable: false
    property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    property bool preferencesReady: false
    property bool paneCollapsed: false
    property real minimumListWidth: Units.dp(240)
    property real preferredListWidth: listPaneWidth
    property string preferenceKey: ""
    property url preferenceLocation: Qt.resolvedUrl("../layout-preferences.ini")
    readonly property real effectiveListWidth: Math.max(minimumListWidth, Math.min(preferredListWidth, width-contentMargin*2-paneSpacing-minimumDetailWidth))
    Settings {
        id: preferences
        location: root.preferenceLocation
        category: root.preferenceKey || "unused"
    }
    Component.onCompleted: {
        if(preferenceKey) { const savedWidth=preferences.value("width",-1); if(savedWidth>0) preferredListWidth=savedWidth; paneCollapsed=preferences.value("collapsed",false); }
        preferencesReady=true;
    }
    onPreferredListWidthChanged: if(preferencesReady && preferenceKey) preferences.setValue("width",preferredListWidth)
    onPaneCollapsedChanged: if(preferencesReady && preferenceKey) preferences.setValue("collapsed",paneCollapsed)
    property bool detailRequested: false
    property string backText: "Back"
    property string listTitle: "Browse"
    property string detailTitle: "Details"
    property var detailKey: ""
    property bool transitionsEnabled: true
    readonly property string widthClass: LayoutTokens.widthClass(width)
    readonly property bool expanded: !paneCollapsed && width >= LayoutTokens.expandedWidth
        && width - contentMargin * 2 >= (resizable ? minimumListWidth : listPaneWidth) + paneSpacing + minimumDetailWidth
    readonly property bool listVisible: expanded || !detailRequested
    readonly property bool detailVisible: expanded || detailRequested
    readonly property bool canGoBack: !expanded && detailRequested
    signal backRequested()

    // Once both panes have been presented, preserve the detail when narrowing.
    onExpandedChanged: if (expanded) detailRequested = true
    function savePanePreferences() { preferences.sync(); }
    function showDetail() {
        detailRequested = true;
        detailHost.forceActiveFocus();
    }
    function showList() {
        paneCollapsed = false;
        detailRequested = false;
        listHost.forceActiveFocus();
    }
    function goBack() {
        if (!canGoBack) return false;
        showList();
        backRequested();
        return true;
    }
    Keys.onPressed: event => {
        if ((event.key === Qt.Key_Back || (event.key === Qt.Key_Left && (event.modifiers & Qt.AltModifier))) && root.goBack())
            event.accepted = true;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.contentMargin
        spacing: root.paneSpacing
        UI.AppBar {
            objectName: "scaffoldAppBar"
            Layout.fillWidth: true
            visible: !root.expanded
            title: root.detailRequested ? root.detailTitle : root.listTitle
            leadingIcon: root.canGoBack ? "arrow_back" : ""
            leadingAccessibleName: root.backText + " to list"
            onLeadingClicked: root.goBack()
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.resizable ? 0 : root.paneSpacing
            LayoutMirroring.enabled: root.mirrored
            LayoutMirroring.childrenInherit: true
            UI.ViewTransition {
                visible: root.listVisible
                direction: -1
                motionEnabled: root.transitionsEnabled && !Motion.reducedMotion
                Layout.fillWidth: !root.expanded
                Layout.preferredWidth: root.expanded ? (root.resizable ? root.effectiveListWidth : root.listPaneWidth) : -1
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                FocusScope {
                    id: listHost
                    objectName: "listPaneHost"
                    anchors.fill: parent
                    Loader { anchors.fill: parent; sourceComponent: root.listPane }
                }
            }
            Item {
                visible: root.resizable && root.expanded
                Layout.preferredWidth: root.paneSpacing
                Layout.fillHeight: true
                z: 2
                UI.PaneResizeHandle {
                    anchors.centerIn: parent
                    height: parent.height
                    mirrored:root.mirrored
                    value: root.effectiveListWidth
                    minimumValue: root.minimumListWidth
                    maximumValue: Math.max(minimumValue, root.width-root.contentMargin*2-root.paneSpacing-root.minimumDetailWidth)
                    onResizeRequested: value => root.preferredListWidth=value
                    onToggleRequested: root.paneCollapsed=true
                }
            }
            UI.ViewTransition {
                visible: root.detailVisible
                viewKey: root.detailKey
                motionEnabled: root.transitionsEnabled && !Motion.reducedMotion
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                FocusScope {
                    id: detailHost
                    objectName: "detailPaneHost"
                    anchors.fill: parent
                    Loader { anchors.fill: parent; sourceComponent: root.detailPane }
                }
            }
        }
    }
}
