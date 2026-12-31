import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A photo's date over its album, a dot and its place.
ColumnLayout {
    id: root
    property string date: ""
    property string album: ""
    property string place: ""
    property color color: "white"
    spacing: Units.dp(4)

    function dateText(date) {
        if (!date) return "";
        const parts = date.split("-").map(Number);
        return Qt.formatDate(new Date(parts[0], parts[1] - 1, parts[2]), "d MMMM yyyy");
    }

    UI.TypeText {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.dateText(root.date)
        typescale: Typography.headline.small
        color: root.color
        elide: Text.ElideRight
    }
    RowLayout {
        Layout.fillWidth: true
        visible: root.album !== "" || root.place !== ""
        spacing: Units.dp(8)
        opacity: 0.85
        UI.TypeText {
            Layout.maximumWidth: root.width * (root.place ? 0.45 : 1)
            text: root.album
            typescale: Typography.title.medium
            color: root.color
            elide: Text.ElideRight
        }
        UI.TypeText {
            visible: root.place !== "" && root.album !== ""
            text: "•"
            typescale: Typography.title.medium
            color: root.color
        }
        UI.MaterialIcon {
            visible: root.place !== ""
            icon: "location_on"
            fill: 1
            iconSize: Units.dp(20)
            color: root.color
        }
        UI.TypeText {
            Layout.fillWidth: true
            visible: root.place !== ""
            text: root.place
            typescale: Typography.title.medium
            color: root.color
            elide: Text.ElideRight
        }
    }
}
