import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A paged grid of one library, collection or folder.
ColumnLayout {
    id: root
    required property var api
    required property var folder      // a view or folder item
    signal openItem(var item)
    signal playItem(var item)
    // TV layout: arrow keys move a highlight around the grid; Up from the top
    // row leaves through exitUp.
    property bool keyboard: false
    property real topInset: 0
    property var restore: null        // {index} from focusState()
    signal exitUp()
    readonly property alias currentIndex: grid.currentIndex
    function takeFocus() { grid.forceActiveFocus(); }
    function focusState() { return {index: grid.currentIndex}; }

    readonly property string collectionType: folder.CollectionType || ""
    readonly property var includeTypes: collectionType === "movies" ? "Movie"
        : collectionType === "tvshows" ? "Series"
        : collectionType === "boxsets" ? "BoxSet" : ""
    readonly property bool recursive: includeTypes.length > 0
    readonly property var sorts: [
        {text: "A–Z", by: "SortName", order: "Ascending"},
        {text: "Recently added", by: "DateCreated,SortName", order: "Descending"},
        {text: "Release date", by: "PremiereDate,ProductionYear,SortName", order: "Descending"}
    ]
    property int sortIndex: 0
    property bool unwatchedOnly: false
    property var items: []
    property int total: -1
    property bool loading: false
    property int generation: 0
    readonly property int pageSize: 100

    spacing: Spacing.space200
    Item { Layout.preferredHeight: root.topInset; visible: root.topInset > 0 }

    function reload() {
        // Responses to an older generation are dropped, so stop waiting for them.
        generation++;
        loading = false;
        items = [];
        total = -1;
        loadMore();
    }
    function loadMore() {
        if (loading || (total >= 0 && items.length >= total)) return;
        loading = true;
        const requested = generation;
        const sort = sorts[sortIndex];
        api.get("/Items", {
            userId: api.userId, parentId: folder.Id, recursive: recursive, includeItemTypes: includeTypes,
            sortBy: sort.by, sortOrder: sort.order, startIndex: items.length, limit: pageSize,
            filters: unwatchedOnly ? "IsUnplayed" : "",
            fields: "PrimaryImageAspectRatio,ProductionYear,Status,EndDate,ChildCount",
            enableImageTypes: "Primary,Thumb,Backdrop"
        }, (error, result) => {
            if (requested !== generation) return;
            loading = false;
            if (error || !result) { total = items.length; return; }
            items = items.concat(result.Items);
            total = result.TotalRecordCount;
            if (restore && restore.index > 0 && restore.index < items.length) { grid.currentIndex = restore.index; grid.positionViewAtIndex(restore.index, GridView.Center); restore = null; }
        });
    }
    onSortIndexChanged: reload()
    onUnwatchedOnlyChanged: reload()
    Component.onCompleted: reload()

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Spacing.space300
        Layout.rightMargin: Spacing.space300
        spacing: Spacing.space150
        UI.SegmentedButton {
            segments: root.sorts.map(sort => ({text: sort.text}))
            selectedIndices: [root.sortIndex]
            onActivated: index => root.sortIndex = index
        }
        UI.Chip {
            variant: "filter"
            text: "Unwatched"
            checkable: true
            checked: root.unwatchedOnly
            onToggled: root.unwatchedOnly = checked
        }
        Item { Layout.fillWidth: true }
        UI.TypeText {
            visible: root.total >= 0
            text: root.total + (root.total === 1 ? " item" : " items")
            typescale: Typography.label.large
            color: UI.Theme.onSurfaceVariant
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        GridView {
            id: grid
            objectName: "libraryGrid"
            anchors.fill: parent
            clip: true
            leftMargin: Spacing.space300
            rightMargin: Spacing.space300
            bottomMargin: Spacing.space400
            readonly property int columns: Math.max(2, Math.floor((width - leftMargin - rightMargin) / Units.dp(168)))
            cellWidth: Math.floor((width - leftMargin - rightMargin) / columns)
            cellHeight: (cellWidth - Spacing.space200) * 1.5 + Units.dp(64)
            boundsBehavior: Flickable.StopAtBounds
            model: root.items
            onAtYEndChanged: if (atYEnd) root.loadMore()
            // Room above the first row for the highlighted card's lift and ring.
            topMargin: root.keyboard ? Spacing.space200 : 0
            keyNavigationEnabled: root.keyboard
            highlightMoveDuration: Motion.duration(Motion.durationMedium2)
            preferredHighlightBegin: height * 0.25
            preferredHighlightEnd: height * 0.75
            highlightRangeMode: root.keyboard ? GridView.ApplyRange : GridView.NoHighlightRange
            onCurrentIndexChanged: if (currentIndex >= root.items.length - columns * 2) root.loadMore()
            Keys.onUpPressed: event => { if (currentIndex < columns) root.exitUp(); else event.accepted = false; }
            Keys.onReturnPressed: if (root.items[currentIndex]) root.openItem(root.items[currentIndex])
            Keys.onEnterPressed: if (root.items[currentIndex]) root.openItem(root.items[currentIndex])
            Keys.onSpacePressed: if (root.items[currentIndex]) root.openItem(root.items[currentIndex])
            Keys.onPressed: event => {
                if ([Qt.Key_P, Qt.Key_MediaPlay, Qt.Key_MediaTogglePlayPause].includes(event.key) && root.items[currentIndex]) {
                    root.playItem(root.items[currentIndex]);
                    event.accepted = true;
                }
            }
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                PosterCard {
                    anchors { left: parent.left; right: parent.right; top: parent.top; rightMargin: Spacing.space200 }
                    api: root.api
                    item: cell.modelData
                    highlighted: root.keyboard && grid.activeFocus && cell.GridView.isCurrentItem
                    onActivated: item => { grid.currentIndex = cell.index; root.openItem(item); }
                    onPlayRequested: item => root.playItem(item)
                    opacity: 0
                    Component.onCompleted: fadeIn.start()
                    NumberAnimation on opacity {
                        id: fadeIn
                        running: false
                        to: 1
                        duration: Motion.duration(Motion.durationMedium2) + (cell.index % grid.columns) * Motion.duration(Motion.durationShort1) / 2
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.easingStandardDecelerate
                    }
                }
            }
            footer: Item {
                width: grid.width
                height: root.loading && root.items.length > 0 ? Units.dp(72) : 0
                UI.LoadingIndicator { anchors.centerIn: parent; visible: parent.height > 0; running: visible }
            }
        }
        UI.ScrollBar {
            flickable: grid
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: Units.dp(4) }
        }
        UI.LoadingIndicator {
            anchors.centerIn: parent
            visible: root.loading && root.items.length === 0
            running: visible
        }
        UI.TypeText {
            anchors.centerIn: parent
            visible: !root.loading && root.total === 0
            text: root.unwatchedOnly ? "You've watched everything here." : "This library is empty."
            typescale: Typography.body.large
            color: UI.Theme.onSurfaceVariant
        }
    }
}
