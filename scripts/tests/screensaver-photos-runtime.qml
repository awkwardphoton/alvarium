import QtQuick
import QtTest
import Quickshell
import "modules/lock" as Lock
import "."

// The screensaver shows photos with captions when ScreensaverPhotos has some,
// pairing portraits, and falls back to the clock when it has none.
Scope {
    FloatingWindow {
        id: window
        visible: true; implicitWidth: 1280; implicitHeight: 720
        Lock.LockScreensaver { id: saver; anchors.fill: parent }
        TestCase {
            id: tests; when: false
            function texts(item, found) {
                found = found || [];
                if (item.visible === false || item.opacity === 0) return found;
                if (item.text !== undefined && typeof item.text === "string" && item.text) found.push(item.text);
                for (const child of item.children ?? []) texts(child, found);
                return found;
            }
            function check() {
                ScreensaverPhotos.photos = [];
                verify(!saver.photoMode);
                saver.knitChance = 0;
                const landscape = Quickshell.env("ALVARIUM_TEST_LANDSCAPE"), portrait = Quickshell.env("ALVARIUM_TEST_PORTRAIT");
                // ALVARIUM_TEST_REMOTE swaps in a live Google Photos URL to check streaming.
                const remote = Quickshell.env("ALVARIUM_TEST_REMOTE");
                ScreensaverPhotos.photos = [{source: remote || landscape, remote: !!remote, width: 400, height: 300, date: "2013-04-06", album: "Backdrops", place: "Borehamwood, United Kingdom"}];
                verify(saver.photoMode);
                saver.active = true;
                tryVerify(() => saver.front.opacity === 1 && saver.front.photos.length === 1, 15000, "the landscape photo did not fade in");
                const shown = texts(saver.front);
                verify(shown.includes("6 April 2013"), shown);
                verify(shown.includes("Backdrops"), shown);
                verify(shown.includes("Borehamwood, United Kingdom"), shown);
                verify(shown.includes("location_on"), shown);
                if (Quickshell.env("ALVARIUM_TEST_SHOT")) {
                    let done = false;
                    saver.grabToImage(result => { result.saveToFile(Quickshell.env("ALVARIUM_TEST_SHOT") + "-landscape.png"); done = true; });
                    tryVerify(() => done, 3000);
                }
                ScreensaverPhotos.photos = [
                    {source: portrait, width: 300, height: 400, date: "", album: "Mine", place: ""},
                    {source: portrait + "?2", width: 300, height: 400, date: "2021-08-14", album: "Mine", place: "Reykjavík, Iceland"}];
                saver.shapedChance = 0;
                saver.advance();
                tryVerify(() => saver.front.photos.length === 2 && saver.front.opacity === 1, 5000, "portraits were not paired");
                verify(!saver.front.shapedLayout);
                // Both dates show, with one place line naming the only place.
                const pair = texts(saver.front);
                verify(pair.includes("14 August 2021"), pair);
                verify(pair.includes("Reykjavík, Iceland"), pair);
                compare(pair.filter(text => text === "Mine").length, 1, pair);
                if (Quickshell.env("ALVARIUM_TEST_SHOT")) {
                    let done = false;
                    saver.grabToImage(result => { result.saveToFile(Quickshell.env("ALVARIUM_TEST_SHOT") + "-portrait.png"); done = true; });
                    tryVerify(() => done, 3000);
                }
                // A shaped pair gets colors from each photo, one caption, and dark text in the corner.
                ScreensaverPhotos.photos = [
                    {source: portrait, width: 300, height: 400, date: "2019-04-07", album: "Backdrops", place: "Borehamwood, United Kingdom"},
                    {source: portrait + "?2", width: 300, height: 400, date: "2021-08-14", album: "Backdrops", place: "Reykjavík, Iceland"}];
                saver.shapedChance = 1;
                saver.advance();
                tryVerify(() => saver.front.shapedLayout && saver.front.opacity === 1, 15000, "the shaped pair did not appear");
                const shaped = texts(saver.front);
                verify(shaped.includes("7 April 2019"), shaped);
                verify(shaped.includes("14 August 2021"), shaped);
                // The pair comes out in either order, and the caption names the first photo's place.
                verify(shaped.includes(saver.front.photos[0].place + " and 1 more"), shaped);
                verify(saver.lightBackdrop);
                verify(["bun", "arch"].includes(saver.front.firstShape) && ["bun", "arch"].includes(saver.front.secondShape));
                verify(String(saver.front.foreground) !== "#ffffff");
                if (Quickshell.env("ALVARIUM_TEST_SHOT")) {
                    tryVerify(() => String(saver.cornerColor) === String(saver.front.foreground), 3000);
                    let done = false;
                    saver.grabToImage(result => { result.saveToFile(Quickshell.env("ALVARIUM_TEST_SHOT") + "-shaped.png"); done = true; });
                    tryVerify(() => done, 3000);
                }
                // A knitted slide lays three prints down one after another.
                ScreensaverPhotos.photos = [
                    {source: landscape, width: 400, height: 300, date: "2021-01-14", album: "Backdrops", place: "Borehamwood, United Kingdom"},
                    {source: portrait, width: 300, height: 400, date: "2021-01-16", album: "Backdrops", place: "Borehamwood, United Kingdom"},
                    {source: portrait + "?3", width: 300, height: 400, date: "2021-02-11", album: "Backdrops", place: "Edgware, United Kingdom"}];
                saver.knitChance = 1;
                saver.advance();
                tryVerify(() => saver.front.knitLayout && saver.front.opacity === 1, 15000, "the knitted slide did not appear");
                verify(saver.lightBackdrop);
                tryVerify(() => ["14 JAN", "16 JAN", "11 FEB"].every(date => texts(saver.front).includes(date)), 5000, "the prints did not all land");
                const knitted = texts(saver.front);
                verify(knitted.includes(saver.front.photos[0].place + " and 1 more"), knitted);
                if (Quickshell.env("ALVARIUM_TEST_SHOT")) {
                    wait(1500);
                    let done = false;
                    saver.grabToImage(result => { result.saveToFile(Quickshell.env("ALVARIUM_TEST_SHOT") + "-knit.png"); done = true; });
                    tryVerify(() => done, 3000);
                }
                console.log("SCREENSAVER_PHOTOS_RUNTIME_PASS");
            }
        }
    }
    Timer { running: true; interval: 1500; onTriggered: { try { tests.check(); } catch (error) { console.log("SCREENSAVER_PHOTOS_RUNTIME_FAIL", error, error.stack); } finally { Qt.quit(); } } }
}
