import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A labelled slider for one sound token, showing its value and unit.
RowLayout {
    id: root
    property string label: ""
    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0.01
    property string unit: ""
    property int decimals: 2
    signal moved(real value)
    spacing: Units.dp(8)

    UI.TypeText {
        Layout.preferredWidth: Units.dp(84)
        text: root.label
        typescale: Typography.body.medium
        color: UI.Theme.onSurfaceVariant
        elide: Text.ElideRight
    }
    UI.Slider {
        id: slider
        Layout.fillWidth: true
        from: root.from
        to: root.to
        stepSize: root.stepSize
        Accessible.name: root.label
        onMoved: root.moved(Number(value.toFixed(root.decimals)))
    }
    // Follows the token, except while dragging.
    Binding { target: slider; property: "value"; value: root.value; when: !slider.pressed }
    UI.TypeText {
        Layout.preferredWidth: Units.dp(56)
        horizontalAlignment: Text.AlignRight
        text: root.value.toFixed(root.decimals) + (root.unit ? " " + root.unit : "")
        typescale: Typography.label.large
        color: UI.Theme.onSurface
    }
}
