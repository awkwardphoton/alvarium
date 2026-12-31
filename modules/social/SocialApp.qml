pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import QtQuick.Layouts
import QtCore
import Quickshell
import "../.."
import "../../components" as UI
import "DemoData.js" as Demo

Scope {
    id: app
    readonly property var applicationWindow: window
    property url stateLocation: Qt.resolvedUrl("social-state.ini")
    property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    property string page: "Home"
    property string query: ""
    property string feed: "For you"
    property string notice: ""
    property var posts: Demo.posts
    property var conversations: Demo.conversations
    property string profileHandle: "you"
    property string attachedImage: ""
    property string attachedAlt: ""
    property string viewedImage: ""
    property string viewedImageAlt: ""
    readonly property var selectedProfile: Demo.profiles.find(p => p.handle === profileHandle) || Demo.profiles[0]
    readonly property var visiblePosts: posts.filter(p => (page !== "Bookmarks" || p.saved) && (page !== "Profile" || p.handle === profileHandle) && (feed !== "Following" || page !== "Home" || p.following || p.handle === "you") && (feed !== "Photos" || page !== "Home" || !!p.image) && (!query || (p.body + p.name + p.topic + p.handle).toLowerCase().includes(query.toLowerCase())))
    readonly property int unreadMessages: conversations.reduce((total, c) => total + (c.unread || 0), 0)
    function showProfile(handle) { profileHandle = handle; page = "Profile"; query = ""; search.text = ""; }
    function follow(handle) {
        const current = posts.find(p => p.handle === handle);
        const next = !current?.following;
        posts = posts.map(p => p.handle === handle ? Object.assign({}, p, {following: next}) : p);
        save();
    }
    function showStory(index) { storyViewer.storyIndex = index; storyViewer.open(); }
    function showImage(source, description) { viewedImage = source; viewedImageAlt = description; imageViewer.open(); }
    function openConversation(handle) {
        if (!conversations.some(c => c.handle === handle)) conversations = conversations.concat([{handle: handle, unread: 0, messages: []}]);
        page = "Messages"; dm.select(handle); save();
    }
    function markRead(handle) { conversations = conversations.map(c => c.handle === handle ? Object.assign({}, c, {unread: 0}) : c); save(); }
    function sendMessage(handle, body, image, description) {
        const message = {from: "you", body: body, image: image, imageAlt: description, time: Qt.formatTime(new Date(), "hh:mm")};
        conversations = conversations.map(c => c.handle === handle ? Object.assign({}, c, {messages: c.messages.concat([message]), unread: 0}) : c);
        save();
    }
    Settings {
        id: storage
        location: app.stateLocation
        category: "SocialPrototype"
        property string postsJson: ""
        property string conversationsJson: ""
        property int demoVersion: 0
    }
    Component.onCompleted: {
        Colors.exportSystemTheme = false;
        ShellSettings.initialise();
        if (storage.postsJson) {
            try {
                const data = JSON.parse(storage.postsJson);
                if (Array.isArray(data) && data.every(p => p.id && typeof p.body === "string" && Array.isArray(p.replies))) {
                    // Enrich the first prototype without losing user posts or interaction state.
                    if (storage.demoVersion < 2) {
                        posts = data.map(p => {
                            const seed = Demo.posts.find(d => d.id === p.id);
                            return seed ? Object.assign({}, seed, p, {image: p.image || seed.image, imageAlt: p.imageAlt || seed.imageAlt, replies: seed.replies.concat(p.replies)}) : p;
                        }).concat(Demo.posts.filter(d => !data.some(p => p.id === d.id)));
                    } else posts = data;
                }
            } catch (e) { notice = "Saved demo posts could not be loaded."; }
        }
        if (storage.conversationsJson) {
            try { const data = JSON.parse(storage.conversationsJson); if (Array.isArray(data) && data.every(c => c.handle && Array.isArray(c.messages))) conversations = data; }
            catch (e) { notice = "Saved messages could not be loaded."; }
        }
        storage.demoVersion = 2;
        save();
    }
    function save() { storage.postsJson = JSON.stringify(posts); storage.conversationsJson = JSON.stringify(conversations); }
    function update(id, key, value) { posts = posts.map(p => p.id === id ? Object.assign({}, p, {[key]: value}) : p); save(); }
    function publish() {
        if ((!draft.text.trim() && !attachedImage) || draft.text.length > 1000) return;
        posts = [ {id: Date.now().toString(), name: "You", handle: "you", initials: "Y", time: "Just now", topic: "Community", body: draft.text.trim(), image: attachedImage, imageAlt: attachedAlt, likes: 0, liked: false, saved: false, following: true, replies: []} ].concat(posts);
        save(); draft.text = ""; attachedImage = ""; attachedAlt = ""; page = "Home"; feed = "For you"; query = ""; search.text = ""; notice = "Posted to your local demo feed";
    }
    C.ApplicationWindow {
        id: window
        visible: true
        width: Units.dp(1660); height: Units.dp(940)
        minimumWidth: Units.dp(360); minimumHeight: Units.dp(560)
        title: "Alvarium Social"
        color: UI.Theme.surface
        LayoutMirroring.enabled: app.mirrored
        LayoutMirroring.childrenInherit: true
        palette.text: UI.Theme.onSurface
        palette.windowText: UI.Theme.onSurface
        palette.base: UI.Theme.surfaceContainer
        palette.highlight: UI.Theme.primary
        onClosing: Qt.quit()
        MediaPicker { id: postImages; parent: window.contentItem; onPicked: (source, description) => { app.attachedImage = source; app.attachedAlt = description; } }
        UI.Dialog {
            id: imageViewer
            objectName: "socialImageViewer"
            parent: window.contentItem
            title: app.viewedImageAlt
            acceptText: "Close"; rejectText: ""
            width: Math.min(window.width - Spacing.space600, Units.dp(1000))
            Image {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(Units.dp(120), Math.min(window.height - Units.dp(240), Units.dp(520)))
                source: app.viewedImage; fillMode: Image.PreserveAspectFit; asynchronous: true
                Accessible.role: Accessible.Graphic; Accessible.name: app.viewedImageAlt
                UI.TypeText { visible: parent.status === Image.Error; anchors.centerIn: parent; text: "Image unavailable. The local file may have moved."; width: parent.width; wrapMode: Text.Wrap }
            }
        }
        UI.Dialog {
            id: storyViewer
            objectName: "socialStoryViewer"
            property int storyIndex: 1
            readonly property var person: Demo.profiles[storyIndex]
            parent: window.contentItem
            title: person.name + " · Today"
            acceptText: "Close"; rejectText: ""
            ColumnLayout {
                Layout.fillWidth: true; spacing: Spacing.space150
                RowLayout {
                    Repeater { model: Demo.profiles.length - 1
                        delegate: Rectangle { required property int index; Layout.fillWidth: true; height: Units.dp(4); radius: Units.md.sys.shape.corner.extraSmall; color: storyViewer.storyIndex - 1 === index ? UI.Theme.primary : UI.Theme.outlineVariant }
                    }
                }
                Image { Layout.fillWidth: true; Layout.preferredHeight: Math.max(Units.dp(120), Math.min(window.height - Units.dp(380), Units.dp(360))); source: Qt.resolvedUrl("assets/" + storyViewer.person.banner + ".svg"); fillMode: Image.PreserveAspectCrop; clip: true; Accessible.role: Accessible.Graphic; Accessible.name: storyViewer.person.name + " story illustration" }
                UI.TypeText { text: storyViewer.person.bio; Layout.fillWidth: true; wrapMode: Text.Wrap }
                RowLayout {
                    UI.IconButton { symbol: Qt.application.layoutDirection === Qt.RightToLeft ? "chevron_right" : "chevron_left"; variant: "tonal"; accessibleName: "Previous story"; enabled: storyViewer.storyIndex > 1; onClicked: storyViewer.storyIndex-- }
                    UI.Button { text: "View profile"; variant: "text"; onClicked: { app.showProfile(storyViewer.person.handle); storyViewer.close(); } }
                    Item { Layout.fillWidth: true }
                    UI.IconButton { symbol: Qt.application.layoutDirection === Qt.RightToLeft ? "chevron_left" : "chevron_right"; variant: "tonal"; accessibleName: "Next story"; enabled: storyViewer.storyIndex < Demo.profiles.length - 1; onClicked: storyViewer.storyIndex++ }
                }
            }
        }
        Rectangle {
            id: socialLayout
            objectName: "socialLayout"
            anchors.fill: parent
            color: UI.Theme.surface
            ColumnLayout {
                anchors.fill: parent; spacing: 0
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: window.width < UI.LayoutTokens.mediumWidth ? Units.dp(152) : Units.dp(88); color: UI.Theme.surfaceContainerLowest
                    GridLayout {
                        columns: window.width < UI.LayoutTokens.mediumWidth ? 3 : 6
                        anchors.fill: parent; anchors.leftMargin: UI.LayoutTokens.margin(window.width); anchors.rightMargin: UI.LayoutTokens.margin(window.width); columnSpacing: Spacing.space200; rowSpacing: Spacing.space100
                        RowLayout {
                            Layout.row: 0; Layout.column: 0
                            Layout.minimumWidth: 0; Layout.fillWidth: window.width < UI.LayoutTokens.mediumWidth
                            Layout.preferredWidth: window.width >= UI.LayoutTokens.expandedWidth ? UI.LayoutTokens.listPaneWidth : Units.dp(132)
                            UI.MaterialIcon { icon: "nest_eco_leaf"; iconSize: Units.dp(34); color: UI.Theme.primary }
                            ColumnLayout { spacing: 0; Layout.fillWidth: true; Layout.minimumWidth: 0
                                UI.TypeText { Layout.fillWidth: true; elide: Text.ElideRight; text: "alvarium social"; typescale: Typography.title.large; color: UI.Theme.primary }
                                UI.TypeText { visible: window.width >= UI.LayoutTokens.expandedWidth; text: "A little closer to your people"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                            }
                        }
                        UI.Search { id: search; objectName: "socialSearch"; inlineSearch: true; Layout.fillWidth: true; Layout.columnSpan: window.width < UI.LayoutTokens.mediumWidth ? 3 : 1; Layout.row: window.width < UI.LayoutTokens.mediumWidth ? 1 : 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 0 : 1; placeholderText: app.page === "Messages" ? "Search the community…" : "Search people, posts, and ideas…"; onTextChanged: { app.query = text; if (app.page === "Messages" && text) app.page = "Discover"; } }
                        UI.IconButton { objectName: "socialHomeButton"; Layout.row: 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 1 : 2; symbol: "home"; variant: app.page === "Home" ? "tonal" : "standard"; accessibleName: "Home"; onClicked: { app.page = "Home"; search.text = ""; } }
                        UI.IconButton { Layout.row: 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 2 : 3; symbol: app.unreadMessages ? "mark_email_unread" : "chat_bubble"; variant: app.page === "Messages" ? "tonal" : "standard"; accessibleName: "Messages, " + app.unreadMessages + " unread"; onClicked: { app.page = "Messages"; search.text = ""; } }
                        UI.IconButton { Layout.row: 0; Layout.column: 4; visible: window.width >= UI.LayoutTokens.mediumWidth; symbol: "explore"; variant: app.page === "Discover" ? "tonal" : "standard"; accessibleName: "Discover"; onClicked: { app.page = "Discover"; search.text = ""; } }
                        UI.Button { Layout.row: 0; Layout.column: 5; visible: window.width >= UI.LayoutTokens.expandedWidth; text: "Y"; variant: "tonal"; Accessible.name: "Your profile"; onClicked: app.showProfile("you") }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Units.dp(1); color: UI.Theme.outlineVariant; opacity: 0.35 }
                }
                RowLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.margins: UI.LayoutTokens.margin(window.width)
                    spacing: Spacing.space300
                    C.ScrollView {
                        visible: window.width >= UI.LayoutTokens.expandedWidth
                        Layout.preferredWidth: UI.LayoutTokens.listPaneWidth
                        Layout.maximumWidth: UI.LayoutTokens.listPaneWidth; Layout.fillHeight: true
                        contentWidth: availableWidth; clip: true
                        C.ScrollBar.vertical.policy: C.ScrollBar.AlwaysOff
                        ColumnLayout {
                            width: parent.width; spacing: Spacing.space250
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: summary.implicitHeight + Units.dp(58) + Spacing.space300; radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerLowest
                                Image { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; anchors.margins: Units.dp(1); height: Units.dp(88); source: Qt.resolvedUrl("assets/shapes.svg"); fillMode: Image.PreserveAspectCrop; clip: true }
                                ColumnLayout { id: summary; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: Spacing.space200; anchors.topMargin: Units.dp(58); spacing: Spacing.space75
                                    Rectangle { Layout.alignment: Qt.AlignHCenter; width: Units.dp(66); height: Units.dp(66); radius: Units.md.sys.shape.corner.extraLargeIncreased; color: UI.Theme.secondaryContainer; border.width: Units.dp(4); border.color: UI.Theme.surfaceContainerLowest
                                        UI.TypeText { anchors.centerIn: parent; text: "Y"; typescale: Typography.headline.medium; color: UI.Theme.onSecondaryContainer }
                                    }
                                    UI.Button { Layout.alignment: Qt.AlignHCenter; text: "Your corner of Alvarium"; variant: "text"; onClicked: app.showProfile("you") }
                                    UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: "@you"; color: UI.Theme.primary; typescale: Typography.body.small }
                                    UI.TypeText { Layout.alignment: Qt.AlignHCenter; text: app.posts.filter(p => p.handle === "you").length + " posts  ·  128 followers"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                                }
                            }
                            UI.NavigationDrawer {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Units.dp(304)
                                currentIndex: ["Home", "Discover", "Messages", "Bookmarks", "Profile"].indexOf(app.page)
                                destinations: [{text:"Home",icon:"home"},{text:"Discover",icon:"explore"},{text:"Messages" + (app.unreadMessages ? " · " + app.unreadMessages : ""),icon:"chat_bubble"},{text:"Bookmarks",icon:"bookmark"},{text:"Profile",icon:"person"}]
                                onActivated: (index, destination) => { if (index === 4) app.profileHandle = "you"; app.page = ["Home", "Discover", "Messages", "Bookmarks", "Profile"][index]; search.text = ""; }
                            }
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: suggestions.implicitHeight + Units.dp(32); radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerLowest
                                ColumnLayout { id: suggestions; anchors.fill: parent; anchors.margins: Spacing.space200; spacing: Spacing.space200
                                    UI.TypeText { text: "People to know"; typescale: Typography.title.medium; color: UI.Theme.primary }
                                    Repeater {
                                        model: Demo.profiles.filter(p => p.handle !== "you").slice(0, 4)
                                        delegate: RowLayout {
                                            id: suggestion
                                            required property var modelData
                                            Layout.fillWidth: true; spacing: Spacing.space100
                                            ContentButton { Layout.preferredWidth: UI.LayoutTokens.minimumTarget; Layout.preferredHeight: UI.LayoutTokens.minimumTarget; Accessible.name: "View " + suggestion.modelData.name + " profile"
                                                background: Rectangle { radius: Units.md.sys.shape.corner.large; color: UI.Theme.secondaryContainer }
                                                contentItem: UI.TypeText { text: suggestion.modelData.initials; color: UI.Theme.onSecondaryContainer; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; typescale: Typography.label.medium }
                                                onClicked: app.showProfile(suggestion.modelData.handle)
                                            }
                                            UI.TypeText { Layout.fillWidth: true; text: suggestion.modelData.name; elide: Text.ElideRight; typescale: Typography.label.medium }
                                            UI.IconButton { readonly property bool followed: !!app.posts.find(p => p.handle === suggestion.modelData.handle && p.following); symbol: followed ? "person_check" : "person_add"; variant: "standard"; accessibleName: (followed ? "Unfollow " : "Follow ") + suggestion.modelData.name; onClicked: app.follow(suggestion.modelData.handle) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.fillHeight: true; spacing: Spacing.space200
                        GridLayout {
                            columns: window.width < UI.LayoutTokens.mediumWidth ? 4 : 5
                            columnSpacing: Spacing.space100; rowSpacing: Spacing.space100
                            visible: window.width < UI.LayoutTokens.expandedWidth || app.page !== "Home"
                            UI.TypeText { Layout.row: 0; Layout.column: 0; Layout.columnSpan: window.width < UI.LayoutTokens.mediumWidth ? 4 : 1; text: app.page === "Home" ? "Your daily orbit" : app.page; typescale: Typography.title.large; Layout.fillWidth: true; wrapMode: Text.Wrap }
                            UI.IconButton { Layout.row: window.width < UI.LayoutTokens.mediumWidth ? 1 : 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 0 : 1; visible: window.width < UI.LayoutTokens.expandedWidth; symbol: "explore"; variant: "standard"; accessibleName: "Discover"; onClicked: { app.page = "Discover"; search.text = ""; } }
                            UI.IconButton { Layout.row: window.width < UI.LayoutTokens.mediumWidth ? 1 : 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 1 : 2; visible: window.width < UI.LayoutTokens.expandedWidth; symbol: "bookmark"; variant: "standard"; accessibleName: "Bookmarks"; onClicked: { app.page = "Bookmarks"; search.text = ""; } }
                            UI.IconButton { Layout.row: window.width < UI.LayoutTokens.mediumWidth ? 1 : 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 2 : 3; visible: window.width < UI.LayoutTokens.expandedWidth; symbol: "person"; variant: "standard"; accessibleName: "Your profile"; onClicked: app.showProfile("you") }
                            UI.IconButton { Layout.row: window.width < UI.LayoutTokens.mediumWidth ? 1 : 0; Layout.column: window.width < UI.LayoutTokens.mediumWidth ? 3 : 4; symbol: "edit"; variant: "tonal"; accessibleName: "Create post"; onClicked: { app.page = "Home"; feedScroll.contentItem.contentY = 0; draft.forceActiveFocus(); } }
                        }
                        MessagesPane {
                            id: dm
                            visible: app.page === "Messages"
                            Layout.fillWidth: true; Layout.fillHeight: true
                            conversations: app.conversations; profiles: Demo.profiles
                            onSendMessage: (handle, body, image, description) => app.sendMessage(handle, body, image, description)
                            onReadConversation: handle => app.markRead(handle)
                            onOpenProfile: handle => app.showProfile(handle)
                            onOpenImage: (source, description) => app.showImage(source, description)
                        }
                        C.ScrollView {
                            id: feedScroll
                            objectName: "socialFeed"
                            visible: app.page !== "Messages"
                            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                            contentWidth: availableWidth
                            ColumnLayout {
                                // Keep posts readable on wide desktops without squeezing small windows.
                                width: Math.min(feedScroll.availableWidth, Math.max(Units.dp(440), feedScroll.availableWidth * 0.5))
                                x: (feedScroll.availableWidth - width) / 2
                                spacing: Spacing.space250
                                StoryStrip { visible: app.page === "Home"; profiles: Demo.profiles; Layout.fillWidth: true; Layout.preferredHeight: Units.dp(200); onOpenStory: index => app.showStory(index); onCreatePost: draft.forceActiveFocus() }
                                ProfileCard {
                                    visible: app.page === "Profile"; Layout.fillWidth: true
                                    profile: app.selectedProfile
                                    postCount: app.posts.filter(p => p.handle === app.profileHandle).length
                                    following: !!app.posts.find(p => p.handle === app.profileHandle && p.following)
                                    onFollow: app.follow(app.profileHandle)
                                    onMessage: app.openConversation(app.profileHandle)
                                }
                                Flow {
                                    visible: app.page === "Discover"; Layout.fillWidth: true; spacing: Spacing.space100
                                    Repeater {
                                        model: Demo.profiles.filter(p => p.handle !== "you" && (!app.query || (p.name + p.handle + p.bio).toLowerCase().includes(app.query.toLowerCase())))
                                        delegate: UI.Button { required property var modelData; text: modelData.name; symbol: "person"; variant: "outlined"; onClicked: app.showProfile(modelData.handle) }
                                    }
                                }
                                Flow { visible: app.page === "Discover"; Layout.fillWidth: true; spacing: Spacing.space100
                                    Repeater { model: ["Design", "Quickshell", "Photography", "Community"]
                                        delegate: UI.Button { required property string modelData; text: "# " + modelData; variant: "tonal"; onClicked: search.text = modelData }
                                    }
                                }
                                Rectangle {
                                    visible: app.page === "Home"; Layout.fillWidth: true
                                    implicitHeight: composer.implicitHeight + Units.dp(32); radius: Units.md.sys.shape.corner.large; color: UI.Theme.surfaceContainerLowest
                                    ColumnLayout { id: composer; anchors.fill: parent; anchors.margins: Spacing.space200; spacing: Spacing.space150
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: Spacing.space150
                                            UI.Button { text: "Y"; variant: "tonal"; Accessible.name: "Your profile"; onClicked: app.showProfile("you") }
                                            C.TextArea { id: draft; objectName: "socialDraft"; Layout.fillWidth: true; Layout.preferredHeight: Math.max(Units.dp(64), contentHeight + topPadding + bottomPadding); placeholderText: "What’s on your mind?"; wrapMode: TextEdit.Wrap; color: UI.Theme.onSurface; placeholderTextColor: UI.Theme.onSurfaceVariant; font: Typography.body.large.font; selectionColor: UI.Theme.primary; selectedTextColor: UI.Theme.onPrimary; padding: Spacing.space150; background: Rectangle { color: UI.Theme.surfaceContainerLow; radius: Units.md.sys.shape.corner.extraSmall; border.width: draft.activeFocus ? Units.dp(3) : 0; border.color: UI.Theme.secondary } Accessible.name: "Write a post" }
                                        }
                                        RowLayout { visible: app.attachedImage.length > 0
                                            Image { source: app.attachedImage; Layout.preferredWidth: Units.dp(140); Layout.preferredHeight: Units.dp(80); fillMode: Image.PreserveAspectFit }
                                            UI.TypeText { text: "Image attached"; Layout.fillWidth: true }
                                            UI.IconButton { symbol: "close"; variant: "standard"; accessibleName: "Remove post image"; onClicked: app.attachedImage = "" }
                                        }
                                        Rectangle { Layout.fillWidth: true; height: Units.dp(1); color: UI.Theme.outlineVariant; opacity: 0.45 }
                                        RowLayout { Layout.fillWidth: true
                                            UI.Button { text: "Photo"; symbol: "add_photo_alternate"; variant: "text"; onClicked: postImages.open() }
                                            UI.TypeText { visible: draft.text.length > 0; text: draft.text.length + " / 1000"; color: UI.Theme.onSurfaceVariant; typescale: Typography.label.small }
                                            Item { Layout.fillWidth: true }
                                            UI.Button { text: "Post"; symbol: "arrow_upward"; enabled: (draft.text.trim().length > 0 || app.attachedImage.length > 0) && draft.text.length <= 1000; onClicked: app.publish() }
                                        }
                                    }
                                }
                                UI.Tabs {
                                    visible: app.page === "Home"
                                    Layout.fillWidth: true
                                    tabs: [{text:"For you"}, {text:"Following"}, {text:"Photos"}]
                                    currentIndex: ["For you", "Following", "Photos"].indexOf(app.feed)
                                    onActivated: index => app.feed = ["For you", "Following", "Photos"][index]
                                }
                                Repeater {
                                    model: app.visiblePosts
                                    delegate: PostCard { required property var modelData; Layout.fillWidth: true; post: modelData; onToggleLike: app.update(post.id, "liked", !post.liked); onToggleSaved: app.update(post.id, "saved", !post.saved); onToggleFollow: app.follow(post.handle); onOpenProfile: handle => app.showProfile(handle); onOpenImage: (source, description) => app.showImage(source, description); onReply: body => app.update(post.id, "replies", post.replies.concat([{handle: "you", name: "You", initials: "Y", body: body, time: "Just now"}])) }
                                }
                                UI.TypeText { visible: app.visiblePosts.length === 0; Layout.fillWidth: true; Layout.margins: Spacing.space300; text: app.query ? "No matches. Try another search." : app.page === "Bookmarks" ? "Save a post to find it here." : app.page === "Profile" ? "Your story starts with your first post." : "Nothing here yet. Follow someone or share a post."; wrapMode: Text.Wrap; color: UI.Theme.onSurfaceVariant }
                                UI.TypeText { Layout.alignment: Qt.AlignHCenter; Layout.margins: Spacing.space200; text: "You’re all caught up. Make something wonderful."; Layout.fillWidth: true; wrapMode: Text.Wrap; typescale: Typography.body.small; color: UI.Theme.onSurfaceVariant }
                            }
                        }
                        Rectangle { visible: app.notice.length > 0; Layout.fillWidth: true; implicitHeight: noticeRow.implicitHeight + Units.dp(12); radius: Units.md.sys.shape.corner.medium; color: UI.Theme.secondaryContainer
                            RowLayout { id: noticeRow; anchors.fill: parent; anchors.margins: Spacing.space75
                                UI.TypeText { Layout.fillWidth: true; Layout.leftMargin: Spacing.space150; text: app.notice; wrapMode: Text.Wrap; color: UI.Theme.onSecondaryContainer }
                                UI.IconButton { symbol: "close"; variant: "standard"; accessibleName: "Dismiss notice"; onClicked: app.notice = "" }
                            }
                        }
                    }
                    C.ScrollView {
                        visible: window.width >= UI.LayoutTokens.extraLargeWidth && app.page !== "Messages"
                        Layout.preferredWidth: UI.LayoutTokens.supportingPaneWidth; Layout.maximumWidth: UI.LayoutTokens.supportingPaneWidth; Layout.fillHeight: true; contentWidth: availableWidth; clip: true
                        C.ScrollBar.vertical.policy: C.ScrollBar.AlwaysOff
                        ColumnLayout {
                            width: parent.width; spacing: Spacing.space250
                            UI.TypeText { text: "COMMUNITY SPOTLIGHT"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: spotlight.implicitHeight + Spacing.space500; radius: Units.md.sys.shape.corner.large; color: UI.Theme.primaryContainer
                                ColumnLayout { id: spotlight; anchors.fill: parent; anchors.margins: Spacing.space250; spacing: Spacing.space150
                                    Image { Layout.fillWidth: true; Layout.preferredHeight: Units.dp(140); source: Qt.resolvedUrl("assets/shapes.svg"); fillMode: Image.PreserveAspectCrop; clip: true }
                                    UI.TypeText { Layout.fillWidth: true; text: "Make room\nfor a little play."; wrapMode: Text.Wrap; typescale: Typography.headline.small; color: UI.Theme.onPrimaryContainer }
                                    UI.TypeText { Layout.fillWidth: true; text: "Fresh ideas from the Alvarium design community."; wrapMode: Text.Wrap; color: UI.Theme.onPrimaryContainer; typescale: Typography.body.small }
                                    UI.Button { text: "Explore design"; symbol: "arrow_outward"; onClicked: { app.page = "Discover"; search.text = "Design"; } }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: nature.implicitHeight + Spacing.space500; radius: Units.md.sys.shape.corner.large; color: UI.Theme.tertiaryContainer
                                ColumnLayout { id: nature; anchors.fill: parent; anchors.margins: Spacing.space250; spacing: Spacing.space125
                                    UI.MaterialIcon { icon: "landscape"; iconSize: Units.dp(36); color: UI.Theme.onTertiaryContainer }
                                    UI.TypeText { Layout.fillWidth: true; text: "Outside is\na good idea."; typescale: Typography.headline.small; color: UI.Theme.onTertiaryContainer }
                                    UI.TypeText { Layout.fillWidth: true; text: "Join Noor’s weekend check-in. Small discoveries welcome."; wrapMode: Text.Wrap; color: UI.Theme.onTertiaryContainer }
                                    Item { Layout.fillHeight: true }
                                    UI.Button { text: "Meet Noor"; variant: "tonal"; onClicked: app.showProfile("noor") }
                                }
                            }
                            UI.TypeText { text: "TRENDING IN YOUR ORBIT"; typescale: Typography.label.small; color: UI.Theme.onSurfaceVariant }
                            Repeater { model: ["Design", "Quickshell", "Photography", "Community"]
                                delegate: UI.Button { required property string modelData; text: "# " + modelData; variant: "text"; onClicked: { app.page = "Discover"; search.text = modelData; } }
                            }
                            UI.TypeText { Layout.fillWidth: true; text: "Alvarium Social · Local frontend demo\nMade for the things you’re making."; wrapMode: Text.Wrap; color: UI.Theme.onSurfaceVariant; typescale: Typography.body.small }
                        }
                    }
                }
            }
        }
    }
}
