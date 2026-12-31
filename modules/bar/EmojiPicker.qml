pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components" as UI
import "LauncherAnswers.js" as Answers

// The emoji picker, opened with Mod+. (scripts/emoji-picker): a sheet over the
// shelf with emoji by category and the ones picked lately first. Type to
// search; the arrows move, Enter or a click copies, then paste with Ctrl+V.
PanelWindow {
    id: root
    readonly property var nativeWindow: root.contentItem.Window.window
    readonly property var categories: ["Recent", "Smileys", "People", "Nature", "Food", "Activities", "Travel", "Objects", "Symbols"]
    readonly property int recentLimit: 24
    // [character, name, popular, category], from scripts/build-emoji-list.
    property var emojiList: []
    // [character, name] pairs, newest first.
    property var recent: []
    property string recentPath: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/alvarium/emoji-recent.json"
    property int category: 0
    readonly property string query: searchField.text.trim()
    readonly property var shown: query
        ? Answers.findEmoji(query, emojiList, 400).map(found => [found.emoji, found.name])
        : category === 0 ? recent : emojiList.filter(entry => entry[3] === category - 1)
    readonly property var currentEntry: shown[grid.currentIndex] ?? null
    property bool focusArmed: false
    visible: false
    color: "transparent"
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "alvarium-emoji"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !sheetMotion.closing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function open() {
        if (root.visible && sheetMotion.targetOpen) return;
        focusArmed = false;
        searchField.clear();
        // Recent first when there is any.
        category = recent.length ? 0 : 1;
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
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
    function remember(entry) {
        recent = [[entry[0], entry[1]]].concat(recent.filter(item => item[0] !== entry[0])).slice(0, recentLimit);
        recentFile.setText(JSON.stringify(recent) + "\n");
    }
    // On the clipboard, ready to paste where you were.
    function choose(entry) {
        if (!entry) return;
        Quickshell.execDetached(["wl-copy", "--", entry[0]]);
        remember(entry);
        close();
    }
    function move(step) {
        if (shown.length) grid.currentIndex = Math.max(0, Math.min(shown.length - 1, grid.currentIndex + step));
    }
    function switchCategory(step) {
        searchField.clear();
        category = (category + step + categories.length) % categories.length;
    }
    onCategoryChanged: { grid.currentIndex = 0; grid.positionViewAtBeginning(); }
    onVisibleChanged: if (!visible) { armGrab.stop(); focusArmed = false; sheetMotion.reset(); }

    FileView {
        path: decodeURIComponent(Qt.resolvedUrl("../../assets/emoji.json").toString().replace(/^file:\/\//, ""))
        onLoaded: { try { root.emojiList = JSON.parse(text()); } catch (error) {} }
    }
    FileView {
        id: recentFile
        path: root.recentPath
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                if (Array.isArray(saved)) root.recent = saved.filter(item => Array.isArray(item) && typeof item[0] === "string").slice(0, root.recentLimit);
            } catch (error) {}
        }
    }
    IpcHandler {
        target: "emoji-" + (root.screen?.name ?? "default")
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
    // The search box keeps focus, so the grid moves by shortcut. Left and Right
    // move the text cursor while there's text to edit.
    Shortcut { sequence: "Up"; enabled: root.visible; onActivated: root.move(-grid.columns) }
    Shortcut { sequence: "Down"; enabled: root.visible; onActivated: root.move(grid.columns) }
    Shortcut { sequence: "Left"; enabled: root.visible && !root.query; onActivated: root.move(-1) }
    Shortcut { sequence: "Right"; enabled: root.visible && !root.query; onActivated: root.move(1) }
    Shortcut { sequence: "Ctrl+Tab"; enabled: root.visible; onActivated: root.switchCategory(1) }
    Shortcut { sequence: "Ctrl+Shift+Tab"; enabled: root.visible; onActivated: root.switchCategory(-1) }

    Rectangle {
        id: surface
        objectName: "emojiSurface"
        x: (root.width - width) / 2
        y: root.height - Units.shelfHeight - Units.dp(8) - height + sheetMotion.offset
        width: Math.min(Units.dp(560), root.width - Units.dp(32))
        height: Math.min(Units.dp(600), root.height - Units.shelfHeight - Units.dp(24))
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

        UI.TypeText {
            id: title
            x: Units.dp(24)
            y: Units.dp(20)
            text: "Emoji"
            typescale: Typography.title.large
            color: UI.Theme.onSurface
        }
        UI.Search {
            id: searchField
            objectName: "emojiSearch"
            x: Units.dp(16)
            y: title.y + title.height + Units.dp(16)
            width: parent.width - Units.dp(32)
            height: implicitHeight
            inlineSearch: true
            placeholderText: "Search emoji"
            onTextChanged: grid.currentIndex = 0
            onDismissRequested: root.close()
            onSearchRequested: root.choose(root.currentEntry)
        }
        UI.Tabs {
            id: tabs
            objectName: "emojiTabs"
            x: Units.dp(8)
            y: searchField.y + searchField.height + Units.dp(8)
            width: parent.width - Units.dp(16)
            scrollable: true
            tabs: root.categories
            currentIndex: root.category
            opacity: root.query ? 0.38 : 1
            onActivated: index => { searchField.clear(); root.category = index; }
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3) } }
        }
        GridView {
            id: grid
            objectName: "emojiGrid"
            readonly property int columns: Math.max(1, Math.floor(width / Units.dp(52)))
            x: Units.dp(16)
            y: tabs.y + tabs.height + Units.dp(12)
            width: parent.width - Units.dp(32)
            height: footer.y - y - Units.dp(8)
            clip: true
            cellWidth: width / columns
            cellHeight: Units.dp(52)
            model: root.shown
            keyNavigationEnabled: false
            highlightMoveDuration: Motion.duration(Motion.durationShort4)
            boundsBehavior: Flickable.StopAtBounds
            delegate: EmojiCell {
                required property var modelData
                required property int index
                objectName: "emojiCell"
                width: GridView.view.cellWidth - Units.dp(4)
                height: GridView.view.cellHeight - Units.dp(4)
                entry: modelData
                current: GridView.isCurrentItem
                onHovered: grid.currentIndex = index
                onActivated: root.choose(modelData)
            }
            // A new category or search fades in rather than snapping.
            onModelChanged: if (visible) fadeIn.restart()
            NumberAnimation { id: fadeIn; target: grid; property: "opacity"; from: 0.4; to: 1; duration: Motion.duration(Motion.durationShort4); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard }
        }
        UI.ScrollBar {
            anchors { top: grid.top; bottom: grid.bottom; right: grid.right }
            flickable: grid
            visibility: "interact"
            style: "standard"
        }
        Column {
            anchors.centerIn: grid
            visible: root.shown.length === 0
            spacing: Units.dp(8)
            UI.MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: root.query ? "search_off" : "history"; iconSize: Units.dp(40); color: UI.Theme.onSurfaceVariant }
            UI.TypeText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.query ? "No emoji match" : "Emoji you pick appear here"
                typescale: Typography.body.large
                color: UI.Theme.onSurfaceVariant
            }
        }
        // The highlighted emoji, large, with its name.
        Rectangle {
            id: footer
            objectName: "emojiFooter"
            x: Units.dp(16)
            y: parent.height - height - Units.dp(16)
            width: parent.width - Units.dp(32)
            height: Units.dp(64)
            radius: Units.md.sys.shape.corner.large
            color: UI.Theme.surfaceContainer
            Text {
                id: footerEmoji
                x: Units.dp(16)
                anchors.verticalCenter: parent.verticalCenter
                text: root.currentEntry?.[0] ?? ""
                font.family: "Noto Color Emoji"
                font.pixelSize: Units.dp(36)
            }
            Column {
                anchors { left: footerEmoji.right; leftMargin: Units.dp(16); right: parent.right; rightMargin: Units.dp(16); verticalCenter: parent.verticalCenter }
                spacing: Units.dp(2)
                UI.TypeText {
                    objectName: "emojiName"
                    width: parent.width
                    text: root.currentEntry ? root.currentEntry[1].charAt(0).toUpperCase() + root.currentEntry[1].slice(1) : ""
                    typescale: Typography.body.large
                    color: UI.Theme.onSurface
                    elide: Text.ElideRight
                }
                UI.TypeText {
                    width: parent.width
                    text: "Enter or click copies; then paste with Ctrl+V"
                    typescale: Typography.body.small
                    color: UI.Theme.onSurfaceVariant
                    elide: Text.ElideRight
                }
            }
        }
    }
}
