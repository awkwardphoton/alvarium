import QtQuick
import QtQuick.Controls as Controls
import ".."

Controls.ComboBox {
    id: root
    implicitWidth: Theme.controlWidth
    implicitHeight: Theme.controlHeight
    opacity: enabled ? 1 : Theme.disabledOpacity
    font: Typography.body.medium.font
    palette.text: Theme.onSurface
    palette.buttonText: Theme.onSurface
    palette.base: Theme.surfaceContainerHighest
    palette.window: Theme.surfaceContainerHigh
    palette.highlight: Theme.secondaryContainer
    palette.highlightedText: Theme.onSecondaryContainer
    background: Rectangle {
        radius: Units.md.sys.shape.corner.medium
        color: Theme.surfaceContainerHighest
        border.width: root.visualFocus ? Units.dp(2) : root.hovered || root.down ? Units.dp(1) : 0
        border.color: root.visualFocus ? Theme.primary : Theme.outline
    }
    contentItem: Text {
        leftPadding: Units.dp(12)
        rightPadding: Units.dp(30)
        text: root.displayText
        font: root.font
        color: Theme.onSurface
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    Controls.ButtonGroup { id: selectionGroup }
    popup: Menu {
        id: choices
        width: root.width
        y: root.height + Units.dp(2)
        onOpened: currentIndex = root.currentIndex
        Instantiator {
            model: root.count
            delegate: MenuItem {
                required property int index
                text: { const currentModel = root.model; return root.textAt(index); }
                Controls.ButtonGroup.group: selectionGroup
                checkable: true
                checked: index === root.currentIndex
                onTriggered: {
                    root.currentIndex = index;
                    root.activated(index);
                }
            }
            onObjectAdded: (index, object) => choices.insertItem(index, object)
            onObjectRemoved: (index, object) => choices.removeItem(object)
        }
    }

}
