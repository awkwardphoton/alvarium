import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// One partial of a timbre: its ratio to the note and its gain.
RowLayout {
    id: root
    property int index: 0
    property real ratio: 1
    property real gain: 1
    property bool removable: true
    signal changed(real ratio, real gain)
    signal removed()
    spacing: Units.dp(4)

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        SoundSlider { Layout.fillWidth: true; label: "× note"; from: 0.25; to: 24; stepSize: 0.01; value: root.ratio; onMoved: value => root.changed(value, root.gain) }
        SoundSlider { Layout.fillWidth: true; label: "Gain"; from: 0; to: 1; stepSize: 0.01; value: root.gain; onMoved: value => root.changed(root.ratio, value) }
    }
    UI.IconButton {
        variant: "standard"
        symbol: "remove"
        accessibleName: "Remove partial " + (root.index + 1)
        enabled: root.removable
        onClicked: root.removed()
    }
}
