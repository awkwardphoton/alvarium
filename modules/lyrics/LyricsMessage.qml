import QtQuick
import "../.."
import "../../components" as UI

// A centred icon and a line or two of text for the viewer's empty states.
UI.Reveal {
    id: root
    property string symbol: "lyrics"
    property string title: ""
    property string detail: ""
    property bool loading: false
    property color foreground: UI.Theme.onSurface
    hiddenScale: 0.96
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Units.dp(6)
        width: parent.width - Units.dp(16) * 2
        spacing: Spacing.space75
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Units.dp(32)
            height: width
            UI.LoadingIndicator {
                anchors.centerIn: parent
                visible: root.loading
                running: root.loading && root.visible
                size: Units.dp(28)
                color: root.foreground
            }
            UI.MaterialIcon {
                anchors.centerIn: parent
                visible: !root.loading
                icon: root.symbol
                iconSize: Units.dp(28)
                color: root.foreground
            }
        }
        UI.TypeText {
            width: parent.width
            text: root.title
            typescale: Typography.title.small
            color: root.foreground
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
        UI.TypeText {
            width: parent.width
            visible: text !== ""
            text: root.detail
            typescale: Typography.body.small
            color: root.foreground
            opacity: 0.8
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }
}
