import QtQuick
import QtQuick.Controls as Controls
import QtTest
import Quickshell
import "modules/lyrics" as LyricsView
import "modules/bar" as Bar

// The lyrics viewer with fake lyrics and a fake player: the line being sung
// follows the position, interpolates between reports, resyncs on a seek and
// sits in the middle of the card; the empty states show when they should.
Scope {
    Component.onCompleted: {
        Colors.exportSystemTheme = false;
        Lyrics.autoLoad = false;
    }
    QtObject {
        id: fakePlayer
        property real position: 0 // seconds, like MprisPlayer
        property bool isPlaying: false
        property bool positionSupported: true
        property bool lengthSupported: true
        property bool canSeek: true
        property real length: 200
    }
    Controls.ApplicationWindow {
        id: window
        visible: true; width: 980; height: 380
        color: Colors.surface
        LyricsView.LyricsCard { id: card; x: 40; y: 40; maxX: 80; maxY: 80 }
        Bar.NowPlayingTile { id: tile; x: 560; y: 40; width: 400 }
        Timer { interval: 300; running: true; onTriggered: tests.check() }
        TestCase {
            id: tests; when: false
            readonly property var fakeLines: [
                {time_ms: 1000, text: "First line"},
                {time_ms: 4000, text: "Second line"},
                {time_ms: 8000, text: ""},
                {time_ms: 12000, text: "Fourth line, after a break"},
                {time_ms: 20000, text: "Last line"}]
            function find(name) {
                const search = item => {
                    if (item.objectName === name) return item;
                    for (const child of item.children) { const found = search(child); if (found) return found; }
                    return null;
                };
                return search(card);
            }
            // Where the current line's centre sits in the synced view.
            function lineCentre() {
                const view = find("lyricsSynced");
                const item = view.focusItem;
                return item.mapToItem(view, 0, item.height / 2).y / view.height;
            }
            function check() {
                Lyrics.player = null;
                Lyrics.viewerOpen = true;
                tryCompare(card, "opacity", 1, 2000);

                // Nothing playing.
                NowPlaying.available = false;
                NowPlaying.trackTitle = "";
                verify(!Lyrics.hasTrack);

                // A track with no lyrics.
                NowPlaying.available = true;
                NowPlaying.identity = "Test player";
                NowPlaying.trackTitle = "Unknown song";
                NowPlaying.trackArtist = "Nobody";
                Lyrics.setLyrics({ok: false, synced: false, lines: [], plain: ""});
                compare(Lyrics.status, "missing");
                tryCompare(find("lyricsMissing"), "opacity", 1, 2000);

                // Synced lyrics.
                NowPlaying.trackTitle = "Test song";
                compare(Lyrics.status, "idle", "a new track clears the old lyrics");
                Lyrics.setLyrics({ok: true, synced: true, lines: fakeLines, plain: ""});
                compare(Lyrics.status, "found");
                tryCompare(find("lyricsSynced"), "opacity", 1, 2000);
                tryCompare(find("lyricsMissing"), "visible", false, 2000);

                Lyrics.sync(0, false);
                compare(Lyrics.currentIndex, -1, "before the first line");
                // The first line waits, dimmed, rather than hidden.
                tryVerify(() => Math.abs(find("lyricsSynced").focusItem.opacity - 0.55) < 0.01, 2000, "first line shows before it is sung");
                Lyrics.sync(4500, false);
                compare(Lyrics.currentIndex, 1);
                Lyrics.sync(3900, false);
                compare(Lyrics.currentIndex, 1, "lines light up a little early");
                Lyrics.sync(12500, false);
                compare(Lyrics.currentIndex, 3);
                // The current line scrolls to just above the middle.
                tryVerify(() => Math.abs(lineCentre() - 0.45) < 0.02, 3000, "current line centred");

                // Paused: the clock stands still.
                wait(300);
                compare(Math.round(Lyrics.positionMs), 12500);
                // Playing: it runs on between position reports.
                Lyrics.sync(9000, true);
                compare(Lyrics.currentIndex, 2);
                wait(400);
                verify(Lyrics.positionMs >= 9300 && Lyrics.positionMs < 10500, "interpolated " + Lyrics.positionMs);
                Lyrics.sync(Lyrics.positionMs, false);

                // A real player: coarse reports are smoothed, jumps (seeks) resync.
                fakePlayer.position = 2;
                fakePlayer.isPlaying = true;
                Lyrics.player = fakePlayer;
                Lyrics.readPlayer();
                compare(Math.round(Lyrics.positionMs / 100), 20);
                compare(Lyrics.currentIndex, 0);
                wait(500);
                fakePlayer.position = 2.3; // a late report, behind the interpolated clock
                verify(Lyrics.positionMs >= 2400, "kept interpolating: " + Lyrics.positionMs);
                fakePlayer.position = 19.9; // seek forward
                verify(Math.abs(Lyrics.positionMs - 19900) < 100, "seek resynced: " + Lyrics.positionMs);
                compare(Lyrics.currentIndex, 4);
                fakePlayer.position = 4.2; // seek back
                compare(Lyrics.currentIndex, 1);
                fakePlayer.isPlaying = false;
                const stopped = Lyrics.positionMs;
                wait(300);
                compare(Lyrics.positionMs, stopped, "pausing stops the clock");
                tryVerify(() => Math.abs(lineCentre() - 0.45) < 0.02, 3000, "centred after a seek");

                // Scrolling stops following; the sung line no longer drives the view.
                const flick = find("lyricsFlick");
                const pill = find("lyricsBackToCurrent");
                compare(pill.visible, false);
                mouseWheel(flick, flick.width / 2, flick.height / 2, 0, -360);
                tryCompare(find("lyricsSynced"), "following", false, 2000);
                tryCompare(pill, "opacity", 1, 2000);
                tryCompare(flick, "moving", false, 3000);
                const scrolled = flick.contentY;
                fakePlayer.position = 12.5; // the song moves on…
                wait(400);
                compare(flick.contentY, scrolled, "…and the view stays where it was scrolled");
                // Back to current follows again.
                mouseClick(pill);
                verify(find("lyricsSynced").following);
                tryVerify(() => Math.abs(lineCentre() - 0.45) < 0.02, 3000, "centred after back to current");
                tryCompare(pill, "visible", false, 2000);
                // Tapping a line plays from it: the one above the sung line.
                compare(Lyrics.currentIndex, 3);
                const previousLine = find("lyricsLines").children.find(item => item.index === 2);
                mouseClick(previousLine, 10, previousLine.height / 2);
                compare(fakePlayer.position, 8, "seeked to the tapped line");
                compare(Lyrics.currentIndex, 2);
                tryVerify(() => Math.abs(lineCentre() - 0.45) < 0.02, 3000, "centred on the tapped line");
                Lyrics.player = null;

                // Unsynced lyrics show as text.
                Lyrics.setLyrics({ok: true, synced: false, lines: [], plain: "Just\nwords"});
                compare(Lyrics.currentIndex, -1);
                tryCompare(find("lyricsSynced"), "visible", false, 2000);

                // Closing fades the card away.
                mouseClick(find("lyricsClose"));
                verify(!Lyrics.viewerOpen);
                tryCompare(card, "visible", false, 2000);

                // The now-playing card's lyrics button toggles the viewer.
                const button = (function search(item) {
                    if (item.objectName === "mediaLyrics") return item;
                    for (const child of item.children) { const found = search(child); if (found) return found; }
                    return null;
                })(tile);
                verify(button && button.visible);
                mouseClick(button);
                verify(Lyrics.viewerOpen);
                mouseClick(button);
                verify(!Lyrics.viewerOpen);
                console.log("LYRICS_RUNTIME_PASS"); Qt.quit();
            }
        }
    }
}
