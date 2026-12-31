import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

// Continue watching, next up and the newest additions to each video library.
Flickable {
    id: root
    required property var api
    property var views: []
    signal openItem(var item)
    signal playItem(var item)

    HomeData { id: data; api: root.api; views: root.views }
    readonly property alias resume: data.resume
    readonly property alias nextUp: data.nextUp
    readonly property alias latest: data.latest
    readonly property alias loading: data.loading

    contentWidth: width
    contentHeight: column.implicitHeight + Spacing.space400
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    function refresh() { data.refresh(); }

    ColumnLayout {
        id: column
        width: root.width
        spacing: Spacing.space400

        Item { Layout.preferredHeight: Spacing.space100 }
        MediaShelf {
            Layout.fillWidth: true
            api: root.api
            title: "Continue watching"
            items: root.resume
            landscape: true
            onActivated: item => root.openItem(item)
            onPlayRequested: item => root.playItem(item)
        }
        MediaShelf {
            Layout.fillWidth: true
            api: root.api
            title: "Next up"
            items: root.nextUp
            landscape: true
            onActivated: item => root.openItem(item)
            onPlayRequested: item => root.playItem(item)
        }
        Repeater {
            model: root.latest
            delegate: MediaShelf {
                required property var modelData
                Layout.fillWidth: true
                api: root.api
                title: "Recently added in " + modelData.view.Name
                items: modelData.items
                onActivated: item => root.openItem(item)
                onPlayRequested: item => root.playItem(item)
            }
        }
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Spacing.space800
            visible: !root.loading && root.resume.length === 0 && root.nextUp.length === 0 && root.latest.every(shelf => shelf.items.length === 0)
            spacing: Spacing.space150
            UI.MaterialIcon { Layout.alignment: Qt.AlignHCenter; icon: "video_library"; iconSize: Units.dp(48); color: UI.Theme.onSurfaceVariant }
            UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: "Nothing here yet"; typescale: Typography.title.medium; color: UI.Theme.onSurface }
            UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: "Add movies or shows to a library on " + root.api.serverName + "."; typescale: Typography.body.medium; color: UI.Theme.onSurfaceVariant }
        }
    }
    UI.LoadingIndicator {
        anchors.centerIn: parent
        visible: root.loading && root.resume.length === 0 && root.nextUp.length === 0
        running: visible
    }
}
