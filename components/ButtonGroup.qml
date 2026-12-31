pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root
    default property alias content: row.data

    enum Arrangement { Connected, Separated }
    enum Shape { Standard, Expressive }
    enum Selection { Actions, Single, Multiple }
    enum Size { ExtraSmall, Small, Medium, Large, ExtraLarge }
    enum DefaultShape { Round, Square }

    property int arrangement: ButtonGroup.Connected
    property int shape: ButtonGroup.Standard
    property int selection: ButtonGroup.Actions
    readonly property bool selectable: selection !== ButtonGroup.Actions
    readonly property bool exclusiveSelection: selection === ButtonGroup.Single
    property int layoutDirection: Qt.LeftToRight
    property string accessibleName: "Button group"
    property int size: 1 // Small
    property int defaultShape: 0 // Round
    // Shape of a selected button; by default it inverts defaultShape.
    property int checkedShape: defaultShape === ButtonGroup.Round ? ButtonGroup.Square : ButtonGroup.Round
    property bool selectionRequired: false
    property bool widthInteraction: true
    readonly property int sizeIndex: Math.max(0, Math.min(4, size))
    readonly property real squareRadius: Units.dp([4, 8, 8, 16, 20][sizeIndex])
    property real buttonHeight: Units.dp([32, 40, 56, 96, 136][sizeIndex])
    property real spacing: arrangement === ButtonGroup.Connected ? Units.dp(2) : Units.dp([18, 12, 8, 8, 8][sizeIndex])
    readonly property var buttons: row.children.filter(child => child.visible && "buttonGroup" in child)
    readonly property var checkedButton: selection === ButtonGroup.Single ? buttons.find(button => button.checked) ?? null : null
    readonly property var checkedButtons: buttons.filter(button => button.checked)
    signal activated(int index, var button)

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    Accessible.role: Accessible.Grouping
    Accessible.name: accessibleName

    // Standard (separated) groups transfer pressed width to immediate neighbours.
    function widthDelta(button) {
        if (!widthInteraction || arrangement === ButtonGroup.Connected) return 0;
        const index = buttons.indexOf(button);
        let delta = 0;
        for (let i = 0; i < buttons.length; ++i) {
            if (!buttons[i].down) continue;
            const neighbours = (i > 0 ? 1 : 0) + (i < buttons.length - 1 ? 1 : 0);
            if (!neighbours) continue;
            const growth = buttons[i].naturalWidth * 0.15;
            if (i === index) delta += growth;
            else if (Math.abs(i - index) === 1) delta -= growth / neighbours;
        }
        return delta;
    }

    function corner(button, left) {
        const round = buttonHeight / 2;
        const base = defaultShape === ButtonGroup.Round ? round : squareRadius;
        if (button.down) return squareRadius;
        if (button.checked) return checkedShape === ButtonGroup.Round ? round : squareRadius;
        if (arrangement === ButtonGroup.Separated) return base;
        const index = buttons.indexOf(button);
        const first = layoutDirection === Qt.RightToLeft ? buttons.length - 1 : 0;
        const last = layoutDirection === Qt.RightToLeft ? 0 : buttons.length - 1;
        return (left ? index === first : index === last) ? base : squareRadius;
    }

    RowLayout {
        id: row
        readonly property var buttonGroupOwner: root
        anchors.fill: parent
        spacing: root.spacing
        layoutDirection: root.layoutDirection
    }
}
