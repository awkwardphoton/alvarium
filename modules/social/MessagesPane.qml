pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import "../.."
import "../../components" as UI

Rectangle {
    id: pane
    required property var conversations
    required property var profiles
    property string selectedHandle: "maya"
    property bool showConversation: false
    readonly property var thread: conversations.find(c => c.handle === selectedHandle) || null
    readonly property var person: profiles.find(p => p.handle === selectedHandle) || profiles[0]
    property string attachment: ""
    property string attachmentAlt: ""
    signal sendMessage(string handle, string body, string image, string description)
    signal readConversation(string handle)
    signal openProfile(string handle)
    signal openImage(string source, string description)
    function select(handle) { selectedHandle = handle; showConversation = true; attachment = ""; message.text = ""; readConversation(handle); scrollEnd.restart(); }
    function send() {
        if (!message.text.trim() && !attachment) return;
        sendMessage(selectedHandle, message.text.trim(), attachment, attachmentAlt);
        message.text = ""; attachment = ""; attachmentAlt = "";
        scrollEnd.restart();
    }
    function sourceFor(image) { return !image ? "" : image.indexOf(":") !== -1 ? image : Qt.resolvedUrl("assets/" + image + ".svg").toString(); }
    radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerLow
    Timer { id: scrollEnd; interval: 80; onTriggered: messages.positionViewAtEnd() }
    MediaPicker { id: imagePicker; parent: pane; onPicked: (source, description) => { pane.attachment = source; pane.attachmentAlt = description; } }
    RowLayout {
        anchors.fill: parent; anchors.margins: Spacing.space150; spacing: Spacing.space200
        ColumnLayout {
            visible: pane.width >= UI.LayoutTokens.expandedWidth || !pane.showConversation
            Layout.preferredWidth: pane.width >= UI.LayoutTokens.expandedWidth ? Units.dp(220) : pane.width - Units.dp(24)
            Layout.maximumWidth: pane.width >= UI.LayoutTokens.expandedWidth ? Units.dp(220) : pane.width - Units.dp(24)
            Layout.fillHeight: true; spacing: Spacing.space100
            UI.TypeText { text: "Your conversations"; typescale: Typography.title.medium; Layout.margins: Spacing.space100 }
            Repeater {
                model: pane.conversations
                delegate: UI.Button {
                    required property var modelData
                    readonly property var person: pane.profiles.find(p => p.handle === modelData.handle)
                    Layout.fillWidth: true
                    text: (person ? person.name : modelData.handle) + (modelData.unread ? " · " + modelData.unread : "")
                    symbol: modelData.unread ? "mark_email_unread" : "chat_bubble"
                    variant: pane.selectedHandle === modelData.handle ? "tonal" : "text"
                    onClicked: pane.select(modelData.handle)
                }
            }
            Item { Layout.fillHeight: true }
            UI.TypeText { Layout.fillWidth: true; text: "Demo conversations\nMessages stay on this device."; wrapMode: Text.Wrap; color: UI.Theme.onSurfaceVariant; typescale: Typography.body.small; Layout.margins: Spacing.space100 }
        }
        ColumnLayout {
            visible: pane.width >= UI.LayoutTokens.expandedWidth || pane.showConversation
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: Spacing.space150
            RowLayout {
                UI.IconButton { visible: pane.width < UI.LayoutTokens.expandedWidth; symbol: Qt.application.layoutDirection === Qt.RightToLeft ? "arrow_forward" : "arrow_back"; variant: "standard"; accessibleName: "Back to conversations"; onClicked: pane.showConversation = false }
                UI.Button { text: pane.person.name; variant: "text"; onClicked: pane.openProfile(pane.selectedHandle) }
                Item { Layout.fillWidth: true }
                UI.TypeText { text: "@" + pane.selectedHandle; color: UI.Theme.onSurfaceVariant; typescale: Typography.body.small }
            }
            ListView {
                id: messages
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: Spacing.space150
                model: pane.thread ? pane.thread.messages : []
                onCountChanged: scrollEnd.restart()
                onContentHeightChanged: scrollEnd.restart()
                onWidthChanged: scrollEnd.restart()
                C.ScrollBar.vertical: C.ScrollBar {}
                delegate: Item {
                    id: entry
                    required property var modelData
                    width: messages.width
                    implicitHeight: bubble.implicitHeight
                    height: implicitHeight
                    readonly property bool own: modelData.from === "you"
                    Rectangle {
                        id: bubble
                        width: Math.min(parent.width - Spacing.space300, Units.dp(440))
                        anchors.right: entry.own ? parent.right : undefined
                        anchors.left: entry.own ? undefined : parent.left
                        implicitHeight: bubbleContent.implicitHeight + Units.dp(24)
                        radius: Units.md.sys.shape.corner.large
                        color: entry.own ? UI.Theme.secondaryContainer : UI.Theme.surfaceContainer
                        ColumnLayout {
                            id: bubbleContent
                            anchors.fill: parent; anchors.margins: Spacing.space150; spacing: Spacing.space100
                            UI.TypeText { visible: text.length > 0; Layout.fillWidth: true; text: entry.modelData.body || ""; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: entry.own ? UI.Theme.onSecondaryContainer : UI.Theme.onSurface }
                            ContentButton {
                                visible: !!entry.modelData.image
                                Layout.fillWidth: true; Layout.preferredHeight: width * 0.6
                                Accessible.name: "Open image: " + (entry.modelData.imageAlt || "Shared image")
                                contentItem: Image { source: pane.sourceFor(entry.modelData.image); fillMode: Image.PreserveAspectCrop; clip: true; asynchronous: true
                                    UI.TypeText { visible: parent.status === Image.Error; anchors.centerIn: parent; text: "Image unavailable" }
                                }
                                onClicked: pane.openImage(pane.sourceFor(entry.modelData.image), entry.modelData.imageAlt || "Shared image")
                            }
                            UI.TypeText { text: entry.modelData.time + (entry.own ? " · Local" : ""); typescale: Typography.label.small; color: entry.own ? UI.Theme.onSecondaryContainer : UI.Theme.onSurfaceVariant; Layout.alignment: Qt.AlignRight }
                        }
                    }
                }
            }
            RowLayout { visible: pane.attachment.length > 0
                Image { source: pane.attachment; Layout.preferredWidth: Units.dp(100); Layout.preferredHeight: Units.dp(65); fillMode: Image.PreserveAspectFit }
                UI.TypeText { text: "Image attached"; Layout.fillWidth: true }
                UI.IconButton { symbol: "close"; variant: "standard"; accessibleName: "Remove image attachment"; onClicked: pane.attachment = "" }
            }
            RowLayout {
                UI.IconButton { symbol: "add_photo_alternate"; variant: "tonal"; accessibleName: "Attach image to message"; onClicked: imagePicker.open() }
                UI.TextField { id: message; Layout.fillWidth: true; placeholderText: "Write a message…"; maximumCharacters: 2000; Accessible.name: "Message text"; onAccepted: pane.send() }
                UI.IconButton { symbol: "send"; accessibleName: "Send message"; enabled: !!pane.thread && (!!message.text.trim() || !!pane.attachment); onClicked: pane.send() }
            }
        }
    }
}
