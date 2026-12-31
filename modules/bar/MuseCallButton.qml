import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A round tonal button on the Muse call screen, its label under it
// (Google Phone's Mute, Keypad, Speaker…).
ColumnLayout {
    id: root
    property string symbol
    property string label
    property bool checked: false
    signal clicked()
    spacing: Spacing.space100
    UI.IconButton {
        Layout.alignment: Qt.AlignHCenter
        objectName: root.objectName + "Button"
        size: 2
        variant: "tonal"
        checkable: true
        checked: root.checked
        enabled: root.enabled
        symbol: root.symbol
        accessibleName: root.label
        // The binding, not the click, decides checked.
        onClicked: { checked = Qt.binding(() => root.checked); root.clicked(); }
    }
    UI.TypeText {
        Layout.alignment: Qt.AlignHCenter
        text: root.label
        typescale: Typography.label.large
        color: Colors.onSurfaceVariant
        opacity: root.enabled ? 1 : 0.38
        Behavior on opacity { NumberAnimation { duration: Motion.duration(Motion.durationShort3) } }
    }
}
