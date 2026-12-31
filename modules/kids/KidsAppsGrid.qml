import QtQuick
import "../.."
import "../../components" as UI

// The grid inside the My apps card on Home: the five most recently used
// allowed apps, and All apps in the last spot, which opens the full list.
Item {
    id: root
    required property var space
    // Whether the card has the keyboard or controller focus.
    property bool focused: false
    property int currentIndex: 0
    readonly property int columns: 3
    readonly property var moreItem: ({key: "all-apps", kind: "more", name: "All apps", symbol: "grid_view", color: KidsStyle.allApps.soft})
    readonly property var items: space.appItems.length ? space.appItems.slice(0, 5).concat([moreItem]) : []
    readonly property real cellWidth: width / columns
    readonly property real cellHeight: height / 2
    readonly property real artSize: Math.min(cellWidth - Units.dp(16), cellHeight - Units.dp(44))

    onItemsChanged: currentIndex = Math.min(currentIndex, Math.max(0, items.length - 1))

    function openAt(index) {
        const item = items[index];
        if (!item) return;
        currentIndex = index;
        if (item.kind === "more") { space.sound("button-pressed"); space.overlay = "apps"; }
        else space.open(item);
    }
    // Moves inside the grid; false when the move leaves it (right off the
    // last column goes to the next card, down off the last row to the nav).
    function input(action) {
        const count = items.length;
        if (!count) return false;
        const column = currentIndex % columns;
        if (action === "left") { if (column === 0) return false; currentIndex--; }
        else if (action === "right") { if (column === columns - 1 || currentIndex + 1 >= count) return false; currentIndex++; }
        else if (action === "up") { if (currentIndex < columns) return false; currentIndex -= columns; }
        else if (action === "down") { if (currentIndex + columns >= count) return false; currentIndex += columns; }
        else if (action === "activate") openAt(currentIndex);
        else return false;
        return true;
    }

    Grid {
        anchors.fill: parent
        columns: root.columns
        Repeater {
            model: root.items
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool focused: root.focused && root.space.keyboardMode && root.currentIndex === index
                onFocusedChanged: if (focused) root.space.say(modelData.name)
                width: root.cellWidth
                height: root.cellHeight
                Accessible.role: Accessible.Button
                Accessible.name: modelData.name
                Accessible.onPressAction: root.openAt(index)

                Item {
                    anchors.fill: parent
                    scale: tap.pressed ? 0.9 : cell.focused ? 1.08 : tap.containsMouse ? 1.04 : 1
                    Behavior on scale {
                        enabled: !Motion.reducedMotion
                        SpringAnimation { spring: Motion.qtSpring(Motion.springFastSpatialStiffness); damping: Motion.springFastSpatialDamping * 0.75; epsilon: 0.001 }
                    }
                    KidsArt {
                        id: art
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: root.artSize
                        height: root.artSize
                        radius: Units.dp(26)
                        item: cell.modelData
                        image: root.space.imageFor(cell.modelData)
                        KidsFocusRing { shown: cell.focused; itemRadius: art.radius }
                    }
                    Text {
                        anchors.top: art.bottom
                        anchors.topMargin: Units.dp(6)
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width - Units.dp(4)
                        text: cell.modelData.name
                        font.family: KidsStyle.family
                        font.pixelSize: Units.dp(15)
                        font.weight: Font.DemiBold
                        color: KidsStyle.ink
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                }
                // A MouseArea so the card's own tap doesn't fire as well.
                MouseArea {
                    id: tap
                    objectName: "kidsMyApp-" + cell.index
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openAt(cell.index)
                }
            }
        }
    }

    // No apps allowed yet.
    Column {
        visible: root.items.length === 0
        anchors.centerIn: parent
        width: parent.width
        spacing: Units.dp(12)
        UI.MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; icon: "apps"; iconSize: Units.dp(72); fill: 1; color: KidsStyle.allApps.soft }
        Text {
            width: parent.width
            text: "Grown-ups: add apps with the lock button."
            font.family: KidsStyle.family
            font.pixelSize: Units.dp(18)
            color: KidsStyle.inkSoft
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }
    }
}
