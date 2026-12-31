import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI
import "../bar" as Bar

// The card shown in free space when widget editing opens: what editing does,
// with Customize to open the widget picker. Bind `shown`; it scales and fades.
UI.Reveal {
    id: root
    signal customizeRequested()
    signal dismissRequested()
    hiddenScale: 0.85
    Accessible.role: Accessible.Dialog
    Accessible.name: "Add, remove, and reorder your widgets in this space"
    Rectangle {
        anchors.fill: parent
        radius: Units.md.sys.shape.corner.extraLarge
        // Larger opposite corners give the card the expressive leaf-like outline.
        topRightRadius: Units.dp(56)
        bottomLeftRadius: Units.dp(56)
        color: UI.Theme.primaryContainer
        Bar.SurfaceElevation { anchors.fill: parent; z: -1; radius: Units.md.sys.shape.corner.extraLarge; level: 2 }
        MouseArea { anchors.fill: parent } // Clicks on the card don't end editing.

        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - Units.dp(48)
            spacing: Units.dp(16)
            UI.MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                icon: "widgets"
                iconSize: Units.dp(32)
                color: UI.Theme.onPrimaryContainer
            }
            UI.TypeText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "Add, remove, and reorder your widgets in this space"
                typescale: Typography.title.large
                color: UI.Theme.onPrimaryContainer
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Units.dp(4)
                spacing: Units.dp(12)
                UI.Button {
                    objectName: "dismissEditHint"
                    variant: "outlined"
                    text: "Dismiss"
                    onClicked: root.dismissRequested()
                }
                UI.Button {
                    objectName: "customizeWidgets"
                    variant: "filled"
                    text: "Customize"
                    onClicked: root.customizeRequested()
                }
            }
        }
    }
}
