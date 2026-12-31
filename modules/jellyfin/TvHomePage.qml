pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import "../.."
import "../../components" as UI

// The TV home page: the highlighted title's artwork and details fill the top,
// rows of posters sit underneath, and the arrow keys move between them.
FocusScope {
    id: root
    required property var api
    property var views: []
    // Height of the tab bar drawn over the top of the page.
    property real topInset: 0
    // {row: key, columns: {key: index}} from focusState(), to come back to.
    property var restore: null
    signal openItem(var item)
    signal playItem(var item)
    signal exitUp()

    HomeData { id: data; api: root.api; views: root.views }
    readonly property alias loading: data.loading
    function refresh() { data.refresh(); }

    // Row keys change only when the libraries do, so rows aren't rebuilt (and
    // focus lost) every time one of them finishes loading.
    readonly property string rowSignature: ["resume", "nextUp"].concat(data.latest.map(shelf => "latest:" + shelf.view.Id)).join("|")
    property var rowKeys: []
    onRowSignatureChanged: rowKeys = rowSignature.split("|")
    function itemsFor(key) {
        if (key === "resume") return data.resume;
        if (key === "nextUp") return data.nextUp;
        const shelf = data.latest.find(entry => "latest:" + entry.view.Id === key);
        return shelf ? shelf.items : [];
    }
    function titleFor(key) {
        if (key === "resume") return "Continue watching";
        if (key === "nextUp") return "Next up";
        const shelf = data.latest.find(entry => "latest:" + entry.view.Id === key);
        return shelf ? "Recently added in " + shelf.view.Name : "";
    }
    property var columns: ({})
    readonly property var currentShelf: rows.currentItem
    readonly property var current: currentShelf && currentShelf.rowFocused ? currentShelf.currentData
        : currentShelf ? currentShelf.currentData : null
    // Kept for the IPC "openFirst" command.
    readonly property var resume: data.resume
    readonly property var nextUp: data.nextUp
    readonly property var latest: data.latest

    function filledRow(from, step) {
        for (let index = from; index >= 0 && index < rowKeys.length; index += step)
            if (itemsFor(rowKeys[index]).length > 0) return index;
        return -1;
    }
    // Until the person moves, the highlight follows the top row as rows load.
    property bool moved: false
    readonly property int topRow: filledRow(0, 1)
    onTopRowChanged: if (!moved && activeFocus && topRow >= 0 && topRow !== rows.currentIndex) focusRow(topRow)
    function focusRow(index) {
        if (index < 0) return;
        const shelf = rows.currentItem;
        if (shelf) columns[rowKeys[rows.currentIndex]] = shelf.currentIndex;
        rows.currentIndex = index;
        Qt.callLater(() => { if (rows.currentItem) rows.currentItem.takeFocus(columns[rowKeys[index]] ?? 0); });
    }
    function takeFocus() {
        const wanted = restore ? rowKeys.indexOf(restore.row) : -1;
        if (restore && restore.columns) columns = Object.assign({}, restore.columns);
        restore = null;
        const index = wanted >= 0 && itemsFor(rowKeys[wanted]).length ? wanted : Math.max(0, filledRow(Math.max(0, rows.currentIndex), 1));
        rows.forceActiveFocus();
        focusRow(filledRow(index, 1) >= 0 ? index : filledRow(0, 1));
    }
    function focusState() {
        const shelf = rows.currentItem;
        const saved = Object.assign({}, columns);
        if (shelf) saved[rowKeys[rows.currentIndex]] = shelf.currentIndex;
        return {row: rowKeys[rows.currentIndex] ?? "", columns: saved};
    }
    // Rows fill in one by one; once something can take focus, give it focus.
    Timer {
        interval: 50
        repeat: true
        running: root.activeFocus && !(rows.currentItem && rows.currentItem.rowFocused)
        onTriggered: if (root.filledRow(0, 1) >= 0) root.takeFocus()
    }

    // ---- Artwork of the highlighted title, crossfaded ----
    property var heroItem: null
    onCurrentChanged: heroDelay.restart()
    // Wait for the highlight to settle, so scrolling a row doesn't load every backdrop.
    Timer { id: heroDelay; interval: 180; onTriggered: root.heroItem = root.current }
    property bool showingA: true
    readonly property string heroSource: heroItem ? api.backdropUrl(heroItem, root.width * Screen.devicePixelRatio) : ""
    onHeroSourceChanged: {
        const next = showingA ? backdropB : backdropA;
        next.source = heroSource;
    }
    Item {
        id: hero
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: parent.height * 0.72
        Image {
            id: backdropA
            anchors.fill: parent
            sourceSize.width: Math.ceil(root.width * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: root.showingA && status === Image.Ready ? 1 : 0
            onStatusChanged: if (status === Image.Ready && source.toString() === root.heroSource) root.showingA = true
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationLong2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
        Image {
            id: backdropB
            anchors.fill: parent
            sourceSize.width: Math.ceil(root.width * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: !root.showingA && status === Image.Ready ? 1 : 0
            onStatusChanged: if (status === Image.Ready && source.toString() === root.heroSource) root.showingA = false
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationLong2); easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.easingStandard } }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.55) }
                GradientStop { position: 0.35; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.2) }
                GradientStop { position: 0.75; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.75) }
                GradientStop { position: 1; color: UI.Theme.surface }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0.9) }
                GradientStop { position: 0.55; color: Qt.rgba(UI.Theme.surface.r, UI.Theme.surface.g, UI.Theme.surface.b, 0) }
            }
        }
    }

    // ---- Details of the highlighted title ----
    ColumnLayout {
        id: details
        objectName: "tvHeroDetails"
        anchors { left: parent.left; top: parent.top; leftMargin: Spacing.space600; topMargin: root.topInset + Spacing.space400 }
        width: Math.min(parent.width * 0.5, Units.dp(760))
        height: rows.y - anchors.topMargin - Spacing.space300
        spacing: Spacing.space150
        opacity: root.heroItem ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationMedium2) } }
        Item { Layout.fillHeight: true }
        Image {
            id: logo
            Layout.preferredWidth: Math.min(Units.dp(380), details.width)
            Layout.preferredHeight: Units.dp(110)
            visible: source.toString().length > 0 && status === Image.Ready
            source: root.api.logoUrl(root.heroItem, Units.dp(380) * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignBottom
            asynchronous: true
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: !logo.visible
            text: !root.heroItem ? "" : root.heroItem.Type === "Episode" ? root.heroItem.SeriesName || root.heroItem.Name : root.heroItem.Name
            typescale: Typography.display.medium
            color: UI.Theme.onSurface
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: !!root.heroItem && root.heroItem.Type === "Episode"
            text: !root.heroItem ? "" : "S" + root.heroItem.ParentIndexNumber + ":E" + root.heroItem.IndexNumber + " · " + root.heroItem.Name
            typescale: Typography.title.large
            color: UI.Theme.onSurface
            elide: Text.ElideRight
        }
        UI.TypeText {
            Layout.fillWidth: true
            text: !root.heroItem ? "" : [root.heroItem.ProductionYear,
                   root.heroItem.RunTimeTicks ? Math.round(root.heroItem.RunTimeTicks / 600000000) + " min" : "",
                   root.heroItem.OfficialRating,
                   root.heroItem.CommunityRating ? "★ " + root.heroItem.CommunityRating.toFixed(1) : "",
                   (root.heroItem.Genres || []).slice(0, 3).join(", ")].filter(Boolean).join("  ·  ")
            typescale: Typography.label.large
            color: UI.Theme.onSurfaceVariant
            elide: Text.ElideRight
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.heroItem ? root.heroItem.Overview || "" : ""
            typescale: Typography.body.large
            color: UI.Theme.onSurface
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }

    // ---- Rows ----
    ListView {
        id: rows
        objectName: "tvRows"
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        // Below the details of the highlighted title, however tall they are.
        y: Math.min(parent.height * 0.7, Math.max(parent.height * 0.5, root.topInset + Spacing.space400 + details.implicitHeight + Spacing.space300))
        height: parent.height - y
        clip: true
        model: root.rowKeys
        keyNavigationEnabled: false
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: 0
        preferredHighlightEnd: Units.dp(40)
        highlightMoveDuration: Motion.duration(Motion.durationMedium4)
        highlightMoveVelocity: -1
        spacing: Spacing.space200
        bottomMargin: height
        delegate: MediaShelf {
            id: shelf
            required property string modelData
            required property int index
            width: ListView.view.width
            height: visible ? implicitHeight : 0
            api: root.api
            keyboard: true
            sideMargin: Spacing.space600
            title: root.titleFor(modelData)
            items: root.itemsFor(modelData)
            landscape: modelData === "resume" || modelData === "nextUp"
            // Rows away from the highlight step back.
            opacity: ListView.isCurrentItem || !root.activeFocus ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationMedium2) } }
            onActivated: item => root.openItem(item)
            onPlayRequested: item => root.playItem(item)
            onCurrentIndexChanged: if (rowFocused) root.moved = true
            onExitUp: { root.moved = true; const above = root.filledRow(index - 1, -1); if (above >= 0) root.focusRow(above); else root.exitUp(); }
            onExitDown: { root.moved = true; const below = root.filledRow(index + 1, 1); if (below >= 0) root.focusRow(below); }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: data.empty
        spacing: Spacing.space150
        UI.MaterialIcon { Layout.alignment: Qt.AlignHCenter; icon: "video_library"; iconSize: Units.dp(48); color: UI.Theme.onSurfaceVariant }
        UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: "Nothing here yet"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
    }
    UI.LoadingIndicator {
        anchors.centerIn: parent
        visible: data.loading && data.resume.length === 0 && data.nextUp.length === 0
        running: visible
    }
}
