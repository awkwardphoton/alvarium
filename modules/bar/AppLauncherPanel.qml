pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI
import "LauncherAnswers.js" as Answers

PanelWindow {
    id: root
    property var triggerItem: null
    property bool focusArmed: false
    readonly property var nativeWindow: root.contentItem.Window.window
    readonly property var applications: Array.from(DesktopEntries.applications.values)
        .filter(entry => !entry.noDisplay && entry.name.trim().length > 0 && entry.execString.trim().length > 0
            && (!entry.runInTerminal || Array.from(entry.categories).includes("TerminalEmulator")))
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property string query: searchField.text.trim().toLocaleLowerCase()
    readonly property var filteredApplications: applications.filter(entry => !query
        || (entry.name + " " + entry.genericName).toLocaleLowerCase().includes(query))
    // Sums, conversions, emoji and Settings pages for what's typed.
    property var emojiList: []
    readonly property var answers: query ? Answers.answer(searchField.text, emojiList) : ({result: null, emoji: [], pages: []})
    function copyText(text) {
        close();
        Quickshell.execDetached(["wl-copy", "--", text]);
    }
    function openSettings(page) {
        close();
        Quickshell.execDetached(["quickshell", "ipc", "-p", decodeURIComponent(Qt.resolvedUrl("../../shell.qml").toString().replace(/^file:\/\//, "")),
            "call", "settings", "openPage", page]);
    }
    // Enter: the answer to a sum, else the first app, else a page or emoji.
    function activateFirst() {
        if (answers.result) copyText(answers.result.copy);
        else if (filteredApplications.length > 0) { close(); filteredApplications[0].execute(); }
        else if (answers.pages.length > 0) openSettings(answers.pages[0].id);
        else if (answers.emoji.length > 0) copyText(answers.emoji[0].emoji);
    }
    FileView {
        path: decodeURIComponent(Qt.resolvedUrl("../../assets/emoji.json").toString().replace(/^file:\/\//, ""))
        onLoaded: { try { root.emojiList = JSON.parse(text()); } catch (error) {} }
    }
    visible: false
    color: "transparent"
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-app-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !sheetMotion.closing
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function open() {
        if (root.visible && sheetMotion.targetOpen) return;
        focusArmed = false;
        searchField.clear();
        appList.contentY = 0;
        visible = true;
        sheetMotion.open();
        armGrab.restart();
    }
    function close() {
        if (!visible || sheetMotion.closing) return;
        armGrab.stop();focusArmed=false;
        sheetMotion.close();
    }
    function toggle() { if (visible && !sheetMotion.closing) close(); else open(); }
    onVisibleChanged: if (!visible) { armGrab.stop(); focusArmed=false; sheetMotion.reset(); }
    UI.SheetMotion {
        id: sheetMotion
        travel: surface.height + Units.shelfHeight + Units.dp(8)
        sheetHeight: surface.height
        onDismissed: root.visible = false
    }
    Rectangle {
        anchors.fill: parent
        color: Colors.scrim
        opacity: 0.32 * sheetMotion.exposure
    }
    IpcHandler {
        target: "app-launcher-" + (root.screen?.name ?? "default")
        function open(): void { root.open(); }
        function close(): void { root.close(); }
        function toggle(): void { root.toggle(); }
    }
    PanelDismissArea {
        anchors.fill: parent
        panel: inputRegion
        active: root.visible && !sheetMotion.closing
        onDismissRequested: root.close()
    }
    Connections {
        target: root.nativeWindow
        function onActiveChanged() {
            if (root.focusArmed && root.visible && !root.nativeWindow.active) root.close();
        }
    }
    Timer {
        id: armGrab
        interval: Motion.durationShort3
        onTriggered: if (root.visible && !sheetMotion.closing) {
            searchField.open();
            root.focusArmed = true;
        }
    }
    Item {
        id: inputRegion
        x: surface.x
        y: surface.y
        width: surface.width + Units.dp(7)
        height: surface.height
    }
    Rectangle {
        id: surface
        objectName: "launcherSheetSurface"
        x: (root.width - width) / 2
        y: root.height - Units.shelfHeight - Units.dp(8) - height + sheetMotion.offset
        width: Math.min(Units.dp(672), root.width - Units.dp(32))
        height: Math.min(Units.dp(720), root.height - Units.shelfHeight - Units.dp(24))
        radius: Units.md.sys.shape.corner.extraLarge
        color: Colors.surface
        enabled: !sheetMotion.closing
        focus: true
        Keys.onEscapePressed: root.close()
        SurfaceElevation {
            anchors.fill: parent
            z: -1
            radius: surface.radius
            level: ElevationStyle.quickSettingsLevel
        }
        Item {
            id: dragArea
            objectName: "launcherSheetDragArea"
            width: parent.width
            height: Units.dp(36)
            DragHandler {
                id: sheetDrag
                target: null
                xAxis.enabled: false
                yAxis.enabled: true
                property real releaseVelocity: 0
                property real lastMotionAt: 0
                onActiveChanged: {
                    if (active) { releaseVelocity=0; lastMotionAt=0; sheetMotion.beginDrag(); }
                    else sheetMotion.release(Date.now()-lastMotionAt < Motion.durationShort2 ? releaseVelocity : 0, false);
                }
                onTranslationChanged: if(active) {lastMotionAt=Date.now();sheetMotion.drag(activeTranslation.y);}
                onCentroidChanged: if(active)releaseVelocity=centroid.velocity.y
            }
            Controls.AbstractButton {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Units.dp(64)
                height: parent.height
                Accessible.name: "Close app launcher"
                onClicked: root.close()
                background: Item {}
                contentItem: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: Units.dp(32)
                        height: Units.dp(4)
                        radius: height/2
                        color: Colors.onSurfaceVariant
                    }
                }
            }
        }
        UI.Search {
            id: searchField
            objectName: "launcherSearch"
            anchors.horizontalCenter: parent.horizontalCenter
            y: Units.dp(42)
            width: Math.min(Units.dp(614), parent.width - Units.dp(58))
            height: implicitHeight
            inlineSearch: true
            placeholderText: "Search apps"
            onTextChanged: appList.contentY = 0
            onDismissRequested: root.close()
            onSearchRequested: root.activateFirst()
        }
        Flickable {
            id: appList
            objectName: "launcherAppList"
            x: 0
            y: searchField.y + searchField.height + Units.dp(27)
            width: surface.width
            height: surface.height - y - Units.dp(29)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            contentWidth: width
            contentHeight: appGrid.y + appGrid.implicitHeight
            LauncherAnswersView {
                id: answersView
                objectName: "launcherAnswers"
                x: Units.dp(24)
                width: surface.width - Units.dp(48)
                answers: root.answers
                onCopyRequested: text => root.copyText(text)
                onPageRequested: page => root.openSettings(page)
            }
            Grid {
                id: appGrid
                x: Units.dp(49)
                y: answersView.visible ? answersView.height + Units.dp(32) : 0
                columns: Math.max(1,Math.min(6,Math.floor((surface.width - Units.dp(98) + columnSpacing) / (iconExtent + columnSpacing))))
                columnSpacing: Units.dp(62)
                rowSpacing: Units.dp(64)
                readonly property real iconExtent: Units.dp(44)
                Repeater {
                    model: root.filteredApplications
                    delegate: Item {
                        id: appItem
                        required property var modelData
                        width: appGrid.iconExtent
                        height: appIcon.height + Units.dp(12) + appLabel.height
                        AppLauncher {
                            id: appIcon
                            entry: appItem.modelData
                            width: appGrid.iconExtent
                            height: width
                            activateAction: () => { root.close(); appItem.modelData.execute(); }
                            onActiveFocusChanged: if (activeFocus) {
                                appList.contentY = Math.max(0, Math.min(appList.contentHeight - appList.height,
                                    appItem.y < appList.contentY ? appItem.y : appItem.y + appItem.height > appList.contentY + appList.height
                                        ? appItem.y + appItem.height - appList.height : appList.contentY));
                            }
                        }
                        UI.TypeText {
                            id: appLabel
                            y: appIcon.height + Units.dp(12)
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: appItem.modelData.name
                            typescale: Typography.label.small
                            color: Colors.onSurface
                            horizontalAlignment: Text.AlignHCenter
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: appIcon.activateAction()
                            }
                        }
                    }
                }
            }
        }
        UI.TypeText {
            anchors.centerIn: appList
            visible: root.filteredApplications.length === 0 && answersView.empty
            text: "No apps found"
            typescale: Typography.body.medium
            color: Colors.onSurfaceVariant
        }
        UI.ScrollBar {
            visibility: "fixed"
            style: "expressive"
            x: surface.width - width
            y: Units.dp(120)
            height: Math.max(0,Math.min(Units.dp(544),surface.height-y-Units.dp(29)))
            flickable: appList
            accessibleName: "App list scroll bar"
            trackColor: Colors.outlineVariant
            thumbColor: Colors.primary
        }
    }
}
