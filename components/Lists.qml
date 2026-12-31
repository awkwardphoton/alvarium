import QtQuick
import ".."

Item {
    id: root
    property bool roundedEnds:false
    property string style: "standard" // standard, segmented
    property string selectionMode: "single-action" // single-action, multi-action, single-select, multi-select
    readonly property var items: Array.from(rows.children).filter(item => item.isListItem === true && (!root.roundedEnds || item.visible))
    default property alias content: rows.data
    signal activated(var item)
    implicitWidth: Math.max(0, ...items.map(item => item.implicitWidth))
    implicitHeight: rows.implicitHeight

    function activate(item) {
        if (selectionMode === "single-select") {
            for (const other of items) other.checked = other === item;
        }
        activated(item);
    }

    Column {
        id: rows
        property var listOwner: root
        width: root.width
        spacing: root.style === "segmented" ? Units.dp(2) : 0
    }
}
