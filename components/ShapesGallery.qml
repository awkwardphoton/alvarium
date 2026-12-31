pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.impl as ControlsImpl
import QtQuick.Layouts
import ".."
import "." as UI
import "../assets/shapes"

UI.SettingsSection {
    id: root
    function shapeLabel(name) {
        let label = name.replace(/-/g, " ");
        if (/^\d+-sided-cookie$/.test(name)) label = name.split("-")[0] + "-sided cookie";
        if (/^\d+-leaf-clover$/.test(name)) label = name.split("-")[0] + "-leaf clover";
        if (name === "ghost-ish") label = "Ghost-ish";
        return label.charAt(0).toUpperCase() + label.slice(1);
    }
    TypeText {
        text: "Material shapes"
        typescale: Typography.title.medium
        color: UI.Theme.onSurface
    }
    TypeText {
        Layout.fillWidth: true
        text: "All 35 shapes, in reference order."
        typescale: Typography.body.medium
        color: UI.Theme.onSurfaceVariant
    }
    GridLayout {
        id: grid
        Layout.fillWidth: true
        columns: 10
        columnSpacing: Units.dp(16)
        rowSpacing: Units.dp(24)
        Repeater {
            model: ShapeGeometry.names
            delegate: ColumnLayout {
                id: sample
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.preferredHeight: Units.dp(136)
                spacing: Units.dp(12)
                ControlsImpl.ColorImage {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Units.dp(80)
                    Layout.preferredHeight: Units.dp(80)
                    source: Qt.resolvedUrl("../assets/shapes/" + sample.modelData + ".svg")
                    sourceSize: Qt.size(240, 240)
                    fillMode: Image.PreserveAspectFit
                    color: UI.Theme.primary
                    smooth: true
                    mipmap: true
                    Accessible.ignored: true
                }
                TypeText {
                    Layout.fillWidth: true
                    text: root.shapeLabel(sample.modelData)
                    typescale: Typography.label.medium
                    color: UI.Theme.onSurface
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    Accessible.name: text
                }
            }
        }
    }
}
