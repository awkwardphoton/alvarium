import QtQuick
import "../.."

// Filter chips (when the items have groups) above a grid of big tiles, with
// the owl when there's nothing yet. The body of each page, and of the All
// apps card.
Item {
    id: root
    required property var space
    // The colours and picture: a page from KidsStyle.pages, or KidsStyle.allApps.
    property var info: KidsStyle.pages[1]
    property bool active: false
    property bool showFocus: false
    property var allItems: []
    property var groupSymbols: ({Puzzles: "extension", Learning: "school", Action: "rocket_launch"})
    property string emptyHint: "Grown-ups: add some with the lock button."
    // Room left under the last row, for the nav bar when it is over the grid.
    property real bottomSpace: Units.dp(170)
    property real sidePadding: KidsStyle.gutter
    readonly property var groups: {
        const seen = [];
        for (const item of allItems) if (item.group && !seen.includes(item.group)) seen.push(item.group);
        return seen;
    }
    readonly property bool hasChips: groups.length > 1
    property string group: ""
    readonly property var items: group && hasChips ? allItems.filter(item => item.group === group) : allItems
    // Which row the keys are on: "chips" or "grid".
    property string focusRow: "grid"
    property int chipIndex: 0
    readonly property alias grid: grid

    onGroupsChanged: if (group && !groups.includes(group)) { group = ""; chipIndex = 0; }
    onActiveChanged: if (active) { focusRow = items.length || !hasChips ? "grid" : "chips"; }

    function chooseChip(index) {
        chipIndex = index;
        group = index === 0 ? "" : groups[index - 1];
        grid.currentIndex = 0;
        space.sound("switch-on");
        space.say(index === 0 ? "All" : groups[index - 1]);
    }
    function input(action) {
        if (focusRow === "chips") {
            if (action === "left") chipIndex = Math.max(0, chipIndex - 1);
            else if (action === "right") chipIndex = Math.min(groups.length, chipIndex + 1);
            else if (action === "activate") chooseChip(chipIndex);
            else if (action === "down") { if (items.length) focusRow = "grid"; else return false; }
            else if (action === "back") return false;
            return true;
        }
        const count = grid.count, columns = Math.max(1, grid.columns);
        let index = grid.currentIndex;
        if (count === 0) {
            if (action === "up" && hasChips) { focusRow = "chips"; return true; }
            return !(action === "down" || action === "back");
        }
        if (action === "left") { if (index % columns > 0) index--; }
        else if (action === "right") { if (index + 1 < count && (index + 1) % columns !== 0) index++; }
        else if (action === "up") {
            if (index >= columns) index -= columns;
            else if (hasChips) { focusRow = "chips"; return true; }
        }
        else if (action === "down") {
            if (index + columns < count) index += columns;
            else if (Math.floor(index / columns) < Math.floor((count - 1) / columns)) index = count - 1;
            else return false;
        }
        else if (action === "activate") { space.open(items[index]); return true; }
        else return false;
        grid.currentIndex = index;
        return true;
    }

    ListView {
        id: chips
        objectName: "kidsChips-" + root.info.key
        visible: root.hasChips
        x: root.sidePadding
        y: Units.dp(28)
        width: parent.width - root.sidePadding * 2
        height: Units.dp(80)
        orientation: ListView.Horizontal
        spacing: Units.dp(14)
        clip: false
        model: [""].concat(root.groups)
        currentIndex: root.chipIndex
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: Units.dp(40)
        preferredHighlightEnd: width - Units.dp(40)
        highlightMoveDuration: Motion.duration(Motion.durationMedium2)
        delegate: KidsChip {
            required property string modelData
            required property int index
            y: Units.dp(8)
            label: modelData || "All"
            symbol: modelData ? (root.groupSymbols[modelData] ?? "folder") : root.info.symbol
            accent: root.info.color
            soft: root.info.soft
            selected: root.group === modelData
            focused: root.showFocus && root.focusRow === "chips" && root.chipIndex === index
            onFocusedChanged: if (focused) root.space.say(label)
            onClicked: root.chooseChip(index)
        }
    }

    GridView {
        id: grid
        objectName: "kidsGrid-" + root.info.key
        readonly property real cell: KidsStyle.tileSize + Units.dp(64)
        readonly property int columns: Math.max(1, Math.floor((parent.width - root.sidePadding * 2) / cell))
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.hasChips ? chips.y + chips.height + Units.dp(8) : Units.dp(36)
        width: columns * cell
        height: parent.height - y
        cellWidth: cell
        cellHeight: KidsStyle.tileSize + Units.dp(96)
        topMargin: Units.dp(12)
        bottomMargin: root.bottomSpace
        clip: true
        model: root.items
        highlightRangeMode: GridView.ApplyRange
        preferredHighlightBegin: Units.dp(12)
        preferredHighlightEnd: height - root.bottomSpace - Units.dp(30)
        highlightMoveDuration: Motion.duration(Motion.durationMedium2)
        boundsBehavior: Flickable.DragAndOvershootBounds
        delegate: KidsTile {
            id: tile
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            item: modelData
            space: root.space
            focused: root.showFocus && root.focusRow === "grid" && grid.currentIndex === index
            onFocusedChanged: if (focused) root.space.say(modelData.name)
            onActivated: { grid.currentIndex = index; root.space.open(modelData); }
            // Tiles pop in one after another when the page or filter changes.
            opacity: 0
            scale: 0.7
            Component.onCompleted: popIn.start()
            ParallelAnimation {
                id: popIn
                SequentialAnimation {
                    PauseAnimation { duration: Motion.duration(Math.min(index, 12) * 35) }
                    NumberAnimation { target: tile; property: "opacity"; to: 1; duration: Motion.duration(Motion.durationShort4) }
                }
                SequentialAnimation {
                    PauseAnimation { duration: Motion.duration(Math.min(index, 12) * 35) }
                    SpringAnimation { target: tile; property: "scale"; to: 1; spring: Motion.qtSpring(Motion.springDefaultSpatialStiffness); damping: Motion.springDefaultSpatialDamping * 0.7; epsilon: 0.001 }
                }
            }
        }
    }

    // Nothing allowed here yet.
    Column {
        visible: root.items.length === 0
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Units.dp(50)
        spacing: Units.dp(14)
        KidsOwl {
            anchors.horizontalCenter: parent.horizontalCenter
            height: Units.dp(170)
            width: height * 200 / 260
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Nothing here yet!"
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(34)
            font.weight: Font.Bold
            color: KidsStyle.ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.emptyHint
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(18)
            color: KidsStyle.inkSoft
        }
    }
}
