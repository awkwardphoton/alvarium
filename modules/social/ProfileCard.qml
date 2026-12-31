pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../.."
import "../../components" as UI

UI.Card {
    id: card
    required property var profile
    property int postCount: 0
    property bool following: false
    signal follow()
    signal message()
    implicitHeight: content.implicitHeight + verticalPadding * 2
    horizontalPadding: Spacing.space200
    verticalPadding: Spacing.space200
    Accessible.name: card.profile.name + " profile"
    color: UI.Theme.surfaceContainer
    ColumnLayout {
        id: content
        Layout.fillWidth: true; spacing: Spacing.space150
        Image { Layout.fillWidth: true; Layout.preferredHeight: Units.dp(130); source: Qt.resolvedUrl("assets/" + card.profile.banner + ".svg"); fillMode: Image.PreserveAspectCrop; clip: true; Accessible.name: "Profile cover illustration" }
        RowLayout {
            Rectangle { width: Units.dp(64); height: Units.dp(64); radius: Units.md.sys.shape.corner.large; color: UI.Theme.secondaryContainer
                UI.TypeText { anchors.centerIn: parent; text: card.profile.initials; color: UI.Theme.onSecondaryContainer; typescale: Typography.headline.small }
            }
            ColumnLayout { Layout.fillWidth: true; spacing: 0
                UI.TypeText { Layout.fillWidth: true; wrapMode: Text.Wrap; text: card.profile.name; typescale: Typography.headline.small }
                UI.TypeText { text: "@" + card.profile.handle; color: UI.Theme.onSurfaceVariant }
            }
        }
        RowLayout {
            visible: card.profile.handle !== "you"
            UI.IconButton { visible: card.profile.handle !== "you"; symbol: "mail"; variant: "tonal"; accessibleName: "Message " + card.profile.name; onClicked: card.message() }
            UI.Button { visible: card.profile.handle !== "you"; text: card.following ? "Following" : "Follow"; variant: card.following ? "outlined" : "filled"; onClicked: card.follow() }
        }
        UI.TypeText { Layout.fillWidth: true; text: card.profile.bio; wrapMode: Text.Wrap }
        UI.TypeText { Layout.fillWidth: true; text: card.profile.location + "  ·  Joined " + card.profile.joined; wrapMode: Text.Wrap; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
        UI.TypeText { Layout.fillWidth: true; wrapMode: Text.Wrap; text: card.postCount + " posts  ·  " + (card.profile.followers + (card.following ? 1 : 0)) + " followers"; typescale: Typography.label.large }
    }
}
