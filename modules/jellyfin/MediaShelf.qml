import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A titled, horizontally scrolling row of items. Hidden while empty.
ColumnLayout {
    id: root
    required property var api
    property string title: ""
    property var items: []
    property bool landscape: false
    property bool showSeries: true
    // TV layout: arrow keys move a highlight along the row, which scrolls to
    // keep it at the left; Up and Down leave the row through exitUp/exitDown.
    property bool keyboard: false
    property real sideMargin: Spacing.space300
    readonly property alias currentIndex: row.currentIndex
    readonly property var currentData: items[row.currentIndex] ?? null
    readonly property bool rowFocused: row.activeFocus
    signal activated(var item)
    signal playRequested(var item)
    signal exitUp()
    signal exitDown()
    function takeFocus(index) {
        if (index !== undefined && index >= 0) row.currentIndex = Math.min(index, items.length - 1);
        row.forceActiveFocus();
    }

    visible: items.length > 0
    spacing: Spacing.space150

    UI.TypeText {
        Layout.leftMargin: root.sideMargin
        text: root.title
        typescale: Typography.title.large
        color: UI.Theme.onSurface
    }
    // Measures one tile so the row can size itself before delegates exist.
    PosterCard {
        id: sizer
        visible: false
        api: root.api
        item: root.items.length ? root.items[0] : null
        landscape: root.landscape
        showSeries: root.showSeries
    }
    ListView {
        id: row
        Layout.fillWidth: true
        // Room for the highlighted card's lift and ring in the TV layout.
        readonly property real lift: root.keyboard ? Spacing.space200 : 0
        Layout.preferredHeight: sizer.implicitHeight + Spacing.space100 + lift * 2
        highlightRangeMode: root.keyboard ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
        preferredHighlightBegin: root.sideMargin
        preferredHighlightEnd: root.sideMargin + sizer.implicitWidth
        highlightMoveDuration: Motion.duration(Motion.durationMedium2)
        highlightMoveVelocity: -1
        keyNavigationEnabled: root.keyboard
        Keys.onUpPressed: root.exitUp()
        Keys.onDownPressed: root.exitDown()
        Keys.onReturnPressed: if (root.currentData) root.activated(root.currentData)
        Keys.onEnterPressed: if (root.currentData) root.activated(root.currentData)
        Keys.onSpacePressed: if (root.currentData) root.activated(root.currentData)
        Keys.onPressed: event => {
            if ([Qt.Key_P, Qt.Key_MediaPlay, Qt.Key_MediaTogglePlayPause].includes(event.key) && root.currentData) {
                root.playRequested(root.currentData);
                event.accepted = true;
            }
        }
        orientation: ListView.Horizontal
        spacing: Spacing.space200
        leftMargin: root.sideMargin
        rightMargin: root.sideMargin
        // The TV layout lets the highlighted card's lift and ring spill over.
        clip: !root.keyboard
        boundsBehavior: Flickable.StopAtBounds
        model: root.items
        delegate: PosterCard {
            required property var modelData
            required property int index
            y: row.lift
            api: root.api
            item: modelData
            landscape: root.landscape
            showSeries: root.showSeries
            highlighted: root.keyboard && row.activeFocus && ListView.isCurrentItem
            onActivated: item => { row.currentIndex = index; root.activated(item); }
            onPlayRequested: item => root.playRequested(item)
            // Staggered entrance when the row first fills.
            opacity: 0
            Component.onCompleted: entrance.start()
            NumberAnimation on opacity {
                id: entrance
                running: false
                to: 1
                duration: Motion.duration(Motion.durationMedium2) + Math.min(index, 8) * Motion.duration(Motion.durationShort1)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.easingStandardDecelerate
            }
        }
        WheelHandler {
            // Vertical wheels scroll the row only when Shift is held; the page scrolls otherwise.
            acceptedModifiers: Qt.ShiftModifier
            onWheel: event => row.flick(event.angleDelta.y * 8, 0)
        }
    }
}
