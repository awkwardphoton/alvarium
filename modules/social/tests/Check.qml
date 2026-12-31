import QtQuick
import Quickshell
import ".." as Social
import "../../.." as Core

// Isolated smoke/visual check. Run with quickshell -p social-check.qml.
Scope {
    id: test
    property int stage: 0
    property bool failed: false
    Social.SocialApp { id: app; stateLocation: "file:///tmp/alvarium-social-spec-check.ini" }
    function check(value, description) {
        if (!value) { failed = true; console.error("FAIL:", description); }
        else console.log("PASS:", description);
    }
    function find(item, name) {
        if (item.objectName === name) return item;
        for (const child of item.children || []) { const found = find(child, name); if (found) return found; }
        return null;
    }
    function capture(name) {
        let item = find(app.applicationWindow.contentItem, "socialLayout");
        if (name === "story" || name === "image-dialog") {
            const objectName = name === "story" ? "socialStoryViewer" : "socialImageViewer";
            const popup = Array.from(app.applicationWindow.contentData).find(o => o.objectName === objectName);
            check(!!popup && popup.opened, name + " opens");
            if (popup) item = popup.contentItem;
        }
        item.grabToImage(result => result.saveToFile("/tmp/alvarium-social-spec-" + name + ".png"));
    }
    Timer {
        interval: 650; running: true; repeat: true
        onTriggered: {
            switch (test.stage++) {
            case 0:
                console.log("Layout direction:", Qt.application.layoutDirection);
                test.check(app.posts.length >= 8, "Demo migration retains/enriches posts");
                app.applicationWindow.width = Core.Units.dp(1660);
                Core.ColorSettings.mode = "light"; Core.Units.fontScale = 1;
                break;
            case 1: test.capture("light"); break;
            case 2:
                app.feed = "Photos";
                test.check(app.visiblePosts.every(p => !!p.image), "Photos filter");
                app.feed = "For you";
                const followed = app.posts.find(p => p.handle === "maya").following;
                app.follow("maya");
                test.check(app.posts.filter(p => p.handle === "maya").every(p => p.following !== followed), "Follow state synchronized across posts");
                app.follow("maya");
                Core.ColorSettings.mode = "dark"; Core.Units.fontScale = 1.5; Core.Motion.reducedMotion = true;
                break;
            case 3: test.capture("dark-large-text"); break;
            case 4:
                app.showProfile("noor");
                test.check(app.visiblePosts.every(p => p.handle === "noor"), "Profile filtering");
                break;
            case 5: test.capture("profile-large-text"); break;
            case 6: app.page = "Home"; app.applicationWindow.width = Core.Units.dp(360); break;
            case 7:
                test.capture("compact-large-text");
                test.check(app.applicationWindow.width <= Core.Units.dp(361), "Compact layout fits 360dp viewport");
                break;
            case 8:
                app.openConversation("noor");
                const n = app.conversations.find(c => c.handle === "noor").messages.length;
                app.sendMessage("noor", "Sample check", "landscape", "Hills illustration");
                test.check(app.conversations.find(c => c.handle === "noor").messages.length === n + 1, "Image message appended");
                test.check(app.conversations.find(c => c.handle === "noor").unread === 0, "Read state updated");
                break;
            case 9: test.capture("compact-dm"); break;
            case 10: app.applicationWindow.width = Core.Units.dp(1660); app.showStory(1); break;
            case 11: test.capture("story"); break;
            case 12: app.showImage(Qt.resolvedUrl("../assets/landscape.svg").toString(), "Landscape illustration"); break;
            case 13: test.capture("image-dialog"); break;
            case 14:
                app.mirrored = true;
                app.page = "Home";
                break;
            case 15:
                const home = test.find(app.applicationWindow.contentItem, "socialHomeButton");
                test.check(home.mirrored, "RTL inherited by controls");
                const stories = test.find(app.applicationWindow.contentItem, "socialStories");
                const first = test.find(app.applicationWindow.contentItem, "socialStory-0");
                const position = first.mapToItem(stories, 0, 0);
                test.check(position.x >= -1 && position.x + first.width <= stories.width + 1, "RTL stories begin at logical start");
                home.forceActiveFocus(Qt.TabFocusReason);
                test.check(home.visualFocus, "Keyboard focus indicator activated");
                test.capture("rtl");
                break;
            case 16:
                console.log(test.failed ? "SOCIAL_CHECK_FAILED" : "SOCIAL_CHECK_PASSED"); Qt.quit(); break;
            }
        }
    }
}
