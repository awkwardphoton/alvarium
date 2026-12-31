pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import "../.."
import "../../components" as UI

UI.Card {
    id: card
    required property var post
    property bool replying: false
    signal toggleLike()
    signal toggleSaved()
    signal toggleFollow()
    signal openProfile(string handle)
    signal openImage(string source, string description)
    signal reply(string body)
    readonly property string imageSource: post.image ? (post.image.indexOf(":") !== -1 ? post.image : Qt.resolvedUrl("assets/" + post.image + ".svg").toString()) : ""
    implicitHeight: content.implicitHeight + verticalPadding * 2
    horizontalPadding: Spacing.space250
    verticalPadding: Spacing.space250
    Accessible.name: card.post.name + " post"
    color: UI.Theme.surfaceContainerLowest
    ColumnLayout {
        id: content
        Layout.fillWidth: true; spacing: Spacing.space200
        RowLayout {
            UI.Button { text: card.post.initials; variant: "tonal"; Accessible.name: "View " + card.post.name + " profile"; onClicked: card.openProfile(card.post.handle) }
            ColumnLayout { spacing: Spacing.space25; Layout.fillWidth: true; Layout.minimumWidth: 0
                ContentButton { Layout.fillWidth: true; Layout.minimumWidth: 0; implicitWidth: UI.LayoutTokens.minimumTarget; implicitHeight: Math.max(UI.LayoutTokens.minimumTarget, author.implicitHeight + Spacing.space100); Accessible.name: "View " + card.post.name + " profile"
                    contentItem: UI.TypeText { id: author; text: card.post.name; wrapMode: Text.Wrap; typescale: Typography.title.medium }
                    onClicked: card.openProfile(card.post.handle)
                }
                UI.TypeText { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "@" + card.post.handle + " · " + card.post.time; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
            }
            UI.IconButton { checkable: true; checked: card.post.following; visible: card.post.handle !== "you"; symbol: card.post.following ? "person_check" : "person_add"; variant: card.post.following ? "standard" : "tonal"; accessibleName: (card.post.following ? "Unfollow " : "Follow ") + card.post.name; onClicked: card.toggleFollow() }
        }
        UI.TypeText { visible: text.length > 0; Layout.fillWidth: true; text: card.post.body; textFormat: Text.PlainText; wrapMode: Text.Wrap; typescale: Typography.body.large }
        ContentButton {
            visible: card.imageSource.length > 0
            Layout.fillWidth: true; Layout.preferredHeight: Math.min(Units.dp(300), width * 0.59)
            Accessible.name: "Open image: " + (card.post.imageAlt || "Post image")
            contentItem: Image { source: card.imageSource; fillMode: Image.PreserveAspectCrop; asynchronous: true; clip: true
                UI.TypeText { visible: parent.status === Image.Error; anchors.centerIn: parent; text: "Image unavailable" }
            }
            onClicked: card.openImage(card.imageSource, card.post.imageAlt || "Post image")
        }
        UI.TypeText { text: "#" + card.post.topic; typescale: Typography.label.medium; color: UI.Theme.primary }
        RowLayout { spacing: Spacing.space50
            UI.Button { checkable: true; checked: card.post.liked; symbol: "favorite"; text: String(card.post.likes + (card.post.liked ? 1 : 0)); variant: card.post.liked ? "tonal" : "text"; Accessible.name: card.post.liked ? "Unlike post" : "Like post"; onClicked: card.toggleLike() }
            UI.Button { symbol: "chat_bubble"; text: String(card.post.replies.length); variant: "text"; Accessible.name: "Reply to post"; onClicked: { card.replying = !card.replying; if (card.replying) response.forceActiveFocus(); } }
            Item { Layout.fillWidth: true }
            UI.IconButton { checkable: true; checked: card.post.saved; symbol: card.post.saved ? "bookmark_added" : "bookmark_add"; variant: card.post.saved ? "tonal" : "standard"; accessibleName: card.post.saved ? "Remove bookmark" : "Bookmark post"; onClicked: card.toggleSaved() }
        }
        Repeater {
            model: card.post.replies
            delegate: Rectangle {
                id: comment
                required property var modelData
                Layout.fillWidth: true; implicitHeight: commentContent.implicitHeight + Units.dp(20); radius: Units.md.sys.shape.corner.medium; color: UI.Theme.surfaceContainer
                ColumnLayout { id: commentContent; anchors.fill: parent; anchors.margins: Spacing.space125; spacing: Spacing.space50
                    ContentButton { Layout.fillWidth: true; implicitWidth: UI.LayoutTokens.minimumTarget; implicitHeight: Math.max(UI.LayoutTokens.minimumTarget, commentAuthor.implicitHeight); Accessible.name: "View " + (comment.modelData.name || "You") + " profile"
                        contentItem: UI.TypeText { id: commentAuthor; wrapMode: Text.Wrap; text: (comment.modelData.name || "You") + " · " + (comment.modelData.time || "Just now"); typescale: Typography.label.medium; color: UI.Theme.primary }
                        onClicked: card.openProfile(comment.modelData.handle || "you")
                    }
                    UI.TypeText { Layout.fillWidth: true; text: typeof comment.modelData === "string" ? comment.modelData : comment.modelData.body; textFormat: Text.PlainText; wrapMode: Text.Wrap }
                }
            }
        }
        RowLayout { visible: card.replying
            UI.TextField { id: response; Layout.fillWidth: true; placeholderText: "Write a reply…"; maximumCharacters: 500; Accessible.name: "Reply text"; onAccepted: if (text.trim()) { card.reply(text.trim()); text = ""; } }
            UI.IconButton { symbol: "send"; accessibleName: "Send reply"; enabled: response.text.trim().length > 0; onClicked: { card.reply(response.text.trim()); response.text = ""; } }
        }
    }
}
