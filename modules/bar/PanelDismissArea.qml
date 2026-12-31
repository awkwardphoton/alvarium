import QtQuick

// Keep dismissal in the popup's own window instead of relying on compositor focus.
Item {
    id: root
    required property Item panel
    property bool active: true
    property bool keyboardEnabled: true
    signal dismissRequested()
    MouseArea {
        anchors.fill: parent
        enabled: root.active
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            const point = root.panel.mapFromItem(root, mouse.x, mouse.y);
            if (point.x < 0 || point.y < 0 || point.x >= root.panel.width || point.y >= root.panel.height)
                root.dismissRequested();
            else mouse.accepted = false;
        }
    }
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: root.active && root.keyboardEnabled
        onActivated: root.dismissRequested()
    }
}
