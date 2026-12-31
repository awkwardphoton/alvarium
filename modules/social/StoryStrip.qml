pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import "../.."
import "../../components" as UI

C.ScrollView {
    id: stories
    objectName: "socialStories"
    required property var profiles
    signal openStory(int index)
    signal createPost()
    function positionStart() {
        if (contentItem && "contentX" in contentItem)
            contentItem.contentX = mirrored ? Math.max(0, contentWidth - availableWidth) : 0;
    }
    Timer { id: startPosition; interval: 80; onTriggered: stories.positionStart() }
    onMirroredChanged: startPosition.restart()
    Component.onCompleted: startPosition.start()
    implicitHeight: Units.dp(200)
    contentHeight: availableHeight
    C.ScrollBar.vertical.policy: C.ScrollBar.AlwaysOff
    C.ScrollBar.horizontal.policy: C.ScrollBar.AlwaysOff
    Row {
        height: stories.availableHeight; spacing: Spacing.space125
        Repeater {
            model: stories.profiles
            delegate: ContentButton {
                id: story
                objectName: "socialStory-" + index
                required property var modelData
                required property int index
                width: Math.max(Units.dp(132), Units.sp(108)); height: stories.availableHeight
                Accessible.name: index === 0 ? "Create a post" : "View " + modelData.name + " story"
                background: Rectangle { radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerLowest; border.width: Units.dp(1); border.color: UI.Theme.outlineVariant }
                contentItem: Item {
                    clip: true
                    Image { anchors.fill: parent; anchors.margins: Units.dp(1); source: Qt.resolvedUrl("assets/" + story.modelData.banner + ".svg"); fillMode: Image.PreserveAspectCrop }

                    Rectangle { x: Units.dp(12); y: Units.dp(12); width: Units.dp(38); height: Units.dp(38); radius: Units.md.sys.shape.corner.large; color: UI.Theme.secondaryContainer; border.width: Units.dp(2); border.color: UI.Theme.primary
                        UI.TypeText { anchors.centerIn: parent; text: story.index === 0 ? "+" : story.modelData.initials; typescale: Typography.label.large; color: UI.Theme.onSecondaryContainer }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom; width: parent.width
                        height: storyTitle.implicitHeight + Spacing.space300
                        color: UI.Theme.inverseSurface
                        UI.TypeText { id: storyTitle; anchors.centerIn: parent; width: parent.width - Spacing.space300; text: story.index === 0 ? "Create post" : story.modelData.name; color: UI.Theme.inverseOnSurface; wrapMode: Text.Wrap; typescale: Typography.label.large }
                    }
                }
                onClicked: if (index === 0) stories.createPost(); else stories.openStory(index)
            }
        }
    }
}
