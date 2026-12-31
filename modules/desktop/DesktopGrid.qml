import QtQuick
import "../.."

// The desktop widget grid: square cells between the top bar and the shelf,
// centred in the leftover space. Negative cell indices count from the far edge,
// so -2 is the second-to-last column or row.
Item {
    id: root
    property real cell: Units.dp(80)
    property real gap: Units.dp(32)
    property real margin: Units.dp(24)
    readonly property real step: cell + gap
    readonly property real areaTop: Units.topBarHeight
    readonly property real areaHeight: height - Units.topBarHeight - Units.shelfHeight
    readonly property int columns: Math.max(1, Math.floor((width - margin * 2 + gap) / step))
    readonly property int rows: Math.max(1, Math.floor((areaHeight - margin * 2 + gap) / step))
    readonly property real originX: (width - (columns * step - gap)) / 2
    readonly property real originY: areaTop + (areaHeight - (rows * step - gap)) / 2

    // Placement with negative indices resolved and clamped onto this grid.
    function resolve(widget) {
        const columnSpan = Math.max(1, Math.min(columns, widget.columns));
        const rowSpan = Math.max(1, Math.min(rows, widget.rows));
        const column = widget.column < 0 ? columns + widget.column : widget.column;
        const row = widget.row < 0 ? rows + widget.row : widget.row;
        return {type: widget.type, columns: columnSpan, rows: rowSpan,
            column: Math.max(0, Math.min(columns - columnSpan, column)),
            row: Math.max(0, Math.min(rows - rowSpan, row))};
    }
    // Store widgets in the far half relative to that edge so they stay put on other screens.
    function anchored(cells) {
        return {type: cells.type, columns: cells.columns, rows: cells.rows,
            column: cells.column + cells.columns / 2 > columns / 2 ? cells.column - columns : cells.column,
            row: cells.row + cells.rows / 2 > rows / 2 ? cells.row - rows : cells.row};
    }
    // Nearest grid line (0…columns or 0…rows) to a coordinate.
    function columnLine(x) { return Math.max(0, Math.min(columns, Math.round((x - originX + gap / 2) / step))); }
    function rowLine(y) { return Math.max(0, Math.min(rows, Math.round((y - originY + gap / 2) / step))); }

    function rect(column, row, columnSpan, rowSpan) {
        const first = column < 0 ? columns + column : column;
        const top = row < 0 ? rows + row : row;
        const x = Math.max(0, Math.min(columns - columnSpan, first));
        const y = Math.max(0, Math.min(rows - rowSpan, top));
        return Qt.rect(originX + x * step, originY + y * step, columnSpan * step - gap, rowSpan * step - gap);
    }
}
