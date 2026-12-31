import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// A step's icon, headline and explanation.
ColumnLayout {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool large: false
    Layout.fillWidth: true
    spacing: Units.dp(12)
    UI.MaterialIcon {
        visible: root.icon.length > 0
        Layout.bottomMargin: Units.dp(4)
        icon: root.icon
        iconSize: Units.dp(36)
        color: UI.Theme.primary
    }
    UI.TypeText {
        Layout.fillWidth: true
        text: root.title
        typescale: root.large ? Typography.headline.large : Typography.headline.medium
        wrapMode: Text.Wrap
    }
    UI.TypeText {
        Layout.fillWidth: true
        visible: root.subtitle.length > 0
        text: root.subtitle
        typescale: Typography.body.large
        color: UI.Theme.onSurfaceVariant
        wrapMode: Text.Wrap
    }
}
