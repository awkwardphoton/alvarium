pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import QtQuick.Dialogs as D
import "../.."
import "../../components" as UI

UI.Dialog {
    id: picker
    signal picked(string source, string description)
    title: "Add an image"
    modal: true
    width: Math.min(Units.dp(520), parent.width - Units.dp(40))
    anchors.centerIn: parent
    acceptText: ""
    rejectText: "Cancel"
    ColumnLayout {
        Layout.fillWidth: true;
        spacing: Spacing.space150
        UI.TypeText { text: "Choose a sample illustration or an image from your device."; wrapMode: Text.Wrap; Layout.fillWidth: true }
        Repeater {
            model: [{file:"desktop",title:"Lavender desktop"}, {file:"landscape",title:"Evening in the hills"}, {file:"shapes",title:"A little shape study"}]
            delegate: UI.ListItem {
                id: option
                required property var modelData
                Layout.fillWidth: true
                text: modelData.title
                backgroundColor: UI.Theme.surfaceContainerHigh
                leading: Component { Item { implicitWidth: Units.dp(96); implicitHeight: Units.dp(64); Image { anchors.fill: parent; source: Qt.resolvedUrl("assets/" + option.modelData.file + ".svg"); fillMode: Image.PreserveAspectCrop } } }
                onClicked: { picker.picked(Qt.resolvedUrl("assets/" + modelData.file + ".svg").toString(), modelData.title); picker.close(); }
            }
        }
        UI.Button { text: "Choose from device"; symbol: "folder_open"; variant: "tonal"; onClicked: { picker.close(); files.open(); } }
    }
    D.FileDialog {
        id: files
        title: "Choose an image"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.gif *.svg)"]
        onAccepted: picker.picked(selectedFile.toString(), "Image from your device")
    }
}
