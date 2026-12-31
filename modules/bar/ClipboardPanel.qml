pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI

// Clipboard history, opened with Mod+V (scripts/clipboard-panel): a sheet over
// the shelf listing recent copies, pinned first. Type to search; Up and Down
// move, Enter or a click copies, then paste as usual with Ctrl+V.
PanelWindow {
    id: root
    readonly property var nativeWindow: root.contentItem.Window.window
    readonly property string query: searchField.text.trim().toLocaleLowerCase()
    readonly property var shown: ClipboardHistory.entries.filter(entry => !query
        || (entry.kind === "image" ? "image picture screenshot" : entry.text ?? "").toLocaleLowerCase().includes(query))
    property bool focusArmed: false
    property date now: new Date()
    visible: false
    color: "transparent"
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !sheetMotion.closing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function open() {
        if (root.visible && sheetMotion.targetOpen) return;
        focusArmed = false;
        now = new Date();
        searchField.clear();
        list.currentIndex = 0;
        list.positionViewAtBeginning();
        ClipboardHistory.refresh();
        visible = true;
        sheetMotion.open();
        armGrab.restart();
    }
    function close() {
        if (!visible || sheetMotion.closing) return;
        armGrab.stop();
        focusArmed = false;
        sheetMotion.close();
    }
    function toggle() { if (visible && !sheetMotion.closing) close(); else open(); }
    // Back on the clipboard, ready to paste where you were.
    function choose(entry) {
        if (!entry) return;
        ClipboardHistory.copy(entry.id);
        close();
    }
    onVisibleChanged: if (!visible) { armGrab.stop(); focusArmed = false; sheetMotion.reset(); }

    IpcHandler {
        target: "clipboard-" + (root.screen?.name ?? "default")
        function open(): void { root.open(); }
        function close(): void { root.close(); }
        function toggle(): void { root.toggle(); }
    }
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
    PanelDismissArea {
        anchors.fill: parent
        panel: surface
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

    Rectangle {
        id: surface
        objectName: "clipboardSurface"
        x: (root.width - width) / 2
        y: root.height - Units.shelfHeight - Units.dp(8) - height + sheetMotion.offset
        width: Math.min(Units.dp(560), root.width - Units.dp(32))
        height: Math.min(Units.dp(640), root.height - Units.shelfHeight - Units.dp(24))
        radius: Units.md.sys.shape.corner.extraLarge
        color: Colors.surface
        enabled: !sheetMotion.closing
        focus: true
        Keys.onEscapePressed: root.close()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onDeletePressed: if (list.currentItem) ClipboardHistory.remove(list.currentItem.entry.id)
        SurfaceElevation {
            anchors.fill: parent
            z: -1
            radius: surface.radius
            level: ElevationStyle.quickSettingsLevel
        }

        UI.TypeText {
            id: title
            x: Units.dp(24)
            y: Units.dp(20)
            text: "Clipboard"
            typescale: Typography.title.large
            color: UI.Theme.onSurface
        }
        UI.Button {
            objectName: "clipboardClear"
            anchors { right: parent.right; rightMargin: Units.dp(12); verticalCenter: title.verticalCenter }
            variant: "text"
            text: "Clear all"
            enabled: ClipboardHistory.entries.some(entry => !entry.pinned)
            onClicked: ClipboardHistory.clear()
        }
        UI.Search {
            id: searchField
            objectName: "clipboardSearch"
            x: Units.dp(16)
            y: title.y + title.height + Units.dp(16)
            width: parent.width - Units.dp(32)
            height: implicitHeight
            inlineSearch: true
            placeholderText: "Search what you've copied"
            onTextChanged: list.currentIndex = 0
            onDismissRequested: root.close()
            onSearchRequested: root.choose(list.currentItem?.entry)
        }
        ListView {
            id: list
            objectName: "clipboardList"
            x: Units.dp(16)
            y: searchField.y + searchField.height + Units.dp(16)
            width: parent.width - Units.dp(32)
            height: hint.y - y - Units.dp(8)
            clip: true
            spacing: Units.dp(8)
            model: root.shown
            highlightMoveDuration: Motion.duration(Motion.durationShort4)
            keyNavigationEnabled: false
            boundsBehavior: Flickable.StopAtBounds
            delegate: ClipboardRow {
                required property var modelData
                required property int index
                objectName: "clipboardRow"
                width: ListView.view.width
                entry: modelData
                now: root.now
                current: ListView.isCurrentItem
                onActivated: root.choose(modelData)
                onPinToggled: ClipboardHistory.pin(modelData.id, !modelData.pinned)
                onRemoved: ClipboardHistory.remove(modelData.id)
            }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
            displaced: Transition { NumberAnimation { property: "y"; duration: Motion.duration(Motion.durationMedium1); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
        UI.ScrollBar {
            anchors { top: list.top; bottom: list.bottom; right: list.right }
            flickable: list
            visibility: "interact"
            style: "standard"
        }
        Column {
            anchors.centerIn: list
            visible: root.shown.length === 0
            spacing: Units.dp(8)
            UI.MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: "content_paste"; iconSize: Units.dp(40); color: UI.Theme.onSurfaceVariant }
            UI.TypeText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.query ? "Nothing copied matches" : "Things you copy appear here"
                typescale: Typography.body.large
                color: UI.Theme.onSurfaceVariant
            }
        }
        UI.TypeText {
            id: hint
            x: Units.dp(24)
            y: parent.height - height - Units.dp(16)
            width: parent.width - Units.dp(48)
            text: "Enter or click copies; then paste with Ctrl+V. Delete removes. Passwords aren't kept."
            typescale: Typography.body.small
            color: UI.Theme.onSurfaceVariant
            wrapMode: Text.WordWrap
        }
    }
}
