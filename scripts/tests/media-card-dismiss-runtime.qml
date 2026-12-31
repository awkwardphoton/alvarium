import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "modules/bar" as Bar

// The shade's media card: a long sideways swipe puts it away and collapses
// it, a short one springs back, and it returns when another track comes on.
// Drags go to the wrapper: dragging the moving tile would map each step
// through its own translation and compound the swipe.
Scope {
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 420; height: 300
        color: Colors.surface
        Bar.SwipeMediaCard { id: card; x: 20; y: 20; width: 376 }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            function check() {
                NowPlaying.restore();
                wait(400);
                verify(card.visible);
                const full = card.implicitHeight;
                verify(full > 0);
                // A short drag settles back.
                mouseDrag(card, 40, 20, 60, 0);
                tryCompare(card, "swipeOffset", 0, 2000);
                verify(!NowPlaying.dismissed);
                // A long one dismisses and collapses the card.
                mouseDrag(card, 40, 20, 220, 0);
                tryCompare(NowPlaying, "dismissed", true, 2000);
                tryCompare(card, "visible", false, 2000);
                // Another track brings it back.
                NowPlaying.available = true;
                NowPlaying.identity = "Test player";
                NowPlaying.trackTitle = "Another song";
                verify(!NowPlaying.dismissed);
                tryCompare(card, "implicitHeight", full, 2000);
                compare(card.swipeOffset, 0);
                // Delete puts it away too.
                card.tile.forceActiveFocus();
                keyClick(Qt.Key_Delete);
                tryCompare(NowPlaying, "dismissed", true, 2000);
                console.log("MEDIA_CARD_DISMISS_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
