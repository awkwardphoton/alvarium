pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."
import "../../components" as UI

// The TV layout: tabs, search, layout and a clock across the top, the page
// underneath. The arrow keys move between them: Up from the top of a page
// reaches the tabs, Down or Enter on a tab goes back into the page.
FocusScope {
    id: root
    required property var client
    required property var api
    property alias search: search
    readonly property var page: pageLoader.item
    readonly property var tabs: [{text: "Home", icon: "home"}].concat(client.views.map(view => ({text: view.Name, icon: client.iconFor(view)})))
    // Tabs, then the search field and the layout button.
    readonly property int stopCount: tabs.length + 2
    property int stop: 0
    readonly property bool barFocused: bar.activeFocus
    signal layoutRequested(var anchor)

    function focusBar() {
        stop = Math.max(0, client.railIndex);
        bar.forceActiveFocus();
    }
    function focusPage() {
        if (page && typeof page.takeFocus === "function") page.takeFocus();
        else pageLoader.forceActiveFocus();
    }
    function activateStop() {
        if (stop < tabs.length) {
            if (stop !== client.railIndex) { focusAfterLoad = true; client.showRoot(stop); }
            else focusPage();
        } else if (stop === tabs.length) search.open();
        else root.layoutRequested(layoutButton);
    }
    property bool focusAfterLoad: true

    Loader {
        id: pageLoader
        objectName: "tvPage"
        anchors.fill: parent
        focus: true
        readonly property string key: root.client.pageKey
        onKeyChanged: load()
        Component.onCompleted: load()
        function load() {
            const entry = root.client.page;
            const common = {api: root.api, topInset: bar.height, restore: entry.focusState || null};
            if (entry.kind === "home") setSource("TvHomePage.qml", Object.assign(common, {views: Qt.binding(() => root.client.views)}));
            else if (entry.kind === "library") setSource("LibraryPage.qml", Object.assign(common, {folder: entry.item, keyboard: true}));
            else setSource("ItemPage.qml", Object.assign(common, {seed: entry.item, keyboard: true}));
        }
        onLoaded: if (root.focusAfterLoad || !bar.activeFocus) Qt.callLater(root.focusPage)
        // A page entering slides up a little and fades in.
        opacity: status === Loader.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationMedium2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandardDecelerate } }
    }
    Connections {
        target: root.page
        ignoreUnknownSignals: true
        function onOpenItem(item) { root.client.openItem(item); }
        function onPlayItem(item, fromStart) { root.client.play(item, fromStart === true); }
        function onExitUp() { root.focusBar(); }
    }
    // Escape or Backspace at the top level reaches the tabs.
    Keys.onPressed: event => {
        if ((event.key === Qt.Key_Escape || event.key === Qt.Key_Backspace || event.key === Qt.Key_Back) && !bar.activeFocus) {
            root.focusBar();
            event.accepted = true;
        }
    }

    FocusScope {
        id: bar
        objectName: "tvBar"
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Units.dp(96)
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.85) }
                GradientStop { position: 1; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0) }
            }
        }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left) root.stop = Math.max(0, root.stop - 1);
            else if (event.key === Qt.Key_Right) root.stop = Math.min(root.stopCount - 1, root.stop + 1);
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) root.activateStop();
            else if (event.key === Qt.Key_Down) { if (root.stop < root.tabs.length && root.stop !== root.client.railIndex) root.activateStop(); else root.focusPage(); }
            else return;
            event.accepted = true;
        }
        RowLayout {
            anchors { fill: parent; leftMargin: Spacing.space600; rightMargin: Spacing.space600 }
            spacing: Spacing.space150
            Repeater {
                model: root.tabs
                delegate: Rectangle {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool current: root.client.railIndex === index
                    readonly property bool highlighted: bar.activeFocus && root.stop === index
                    objectName: "tvTab" + index
                    Layout.preferredHeight: Units.dp(48)
                    Layout.preferredWidth: label.implicitWidth + Spacing.space400
                    radius: height / 2
                    color: highlighted ? UI.Theme.primary : current ? UI.Theme.secondaryContainer : "transparent"
                    scale: highlighted ? 1.08 : 1
                    Behavior on color { ColorAnimation { duration: Motion.duration(Motion.durationShort4) } }
                    Behavior on scale {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping; epsilon: 0.001 }
                    }
                    UI.TypeText {
                        id: label
                        anchors.centerIn: parent
                        text: tab.modelData.text
                        typescale: Typography.title.medium
                        color: tab.highlighted ? UI.Theme.onPrimary : tab.current ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface
                    }
                    TapHandler { onTapped: { root.stop = tab.index; root.focusAfterLoad = true; root.client.showRoot(tab.index); } }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
            Item { Layout.fillWidth: true }
            UI.Search {
                id: search
                objectName: "tvSearch"
                Layout.preferredWidth: Units.dp(300)
                Layout.minimumWidth: 0
                compact: true
                placeholderText: "Search " + root.api.serverName
                filterSuggestions: false
                busy: root.client.searchPending
                suggestions: root.client.searchSuggestions
                onTextChanged: root.client.searchFor(text)
                onSearchRequested: root.client.searchFor(text)
                onResultActivated: result => { close(); clear(); root.focusAfterLoad = true; root.client.openItem(result.item); }
                UI.FocusRing {
                    shown: bar.activeFocus && root.stop === root.tabs.length
                    targetRadius: height / 2
                    border.color: UI.Theme.primary
                }
            }
            UI.AppBarIconButton {
                id: layoutButton
                objectName: "tvLayoutButton"
                symbol: "tv"
                accessibleName: "Layout"
                focusPolicy: Qt.NoFocus
                onClicked: root.layoutRequested(layoutButton)
                UI.FocusRing {
                    shown: bar.activeFocus && root.stop === root.tabs.length + 1
                    targetRadius: width / 2
                    border.color: UI.Theme.primary
                }
            }
            UI.TypeText {
                Layout.leftMargin: Spacing.space200
                text: Qt.formatTime(clock.date, Qt.locale().timeFormat(Locale.ShortFormat))
                typescale: Typography.title.large
                color: UI.Theme.onSurface
                SystemClock { id: clock; precision: SystemClock.Minutes }
            }
        }
    }
}
