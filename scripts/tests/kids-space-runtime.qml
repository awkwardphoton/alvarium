import QtQuick
import QtTest
import Quickshell
import "modules/kids" as Kids

// Kids Space starts on the grown-ups' setup, saves the chosen apps, greets
// the child by name, and moves through cards, pages, the parent gate and
// Paint with the same input() keys and controllers use. Set KIDS_CAPTURE to
// a folder to save a screenshot of each screen.
ShellRoot {
    Kids.KidsSpace { id: kids }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        // The part being checked, reported if one fails.
        property string step: ""
        function shot(name) {
            const folder = Quickshell.env("KIDS_CAPTURE");
            if (!folder) return;
            wait(900);
            const grabbed = find(kids.window.contentItem, "kidsStage").grabToImage(result => result.saveToFile(folder + "/" + name + ".png"));
            if (!grabbed) console.log("KIDS_SHOT_FAILED", name);
            wait(300);
        }
        function videosFound() {
            for (let tries = 0; tries < 30 && kids.videos.length === 0; tries++) wait(100);
            return kids.videos.length > 0;
        }
        function check() {
            const content = kids.window.contentItem;
            step = "loading";
            tryVerify(() => !kids.loading, 8000, "the loading screen goes");
            // The test window can still be getting its final size; clicks
            // land wrongly while everything moves.
            for (let size = ""; size !== content.width + "x" + content.height; wait(300)) size = content.width + "x" + content.height;
            compare(kids.overlay, "parent", "with no settings yet, setup opens first");
            shot("setup");

            // A grown-up allows some games and drawing apps and names the child.
            step = "A grown-up allows some games and drawing apps and names the child.";
            const panel = find(content, "kidsParent");
            const games = kids.apps.filter(entry => kids.pageFor(entry) === "play" && kids.categories(entry).includes("Game")).slice(0, 5);
            const drawing = kids.apps.filter(entry => kids.pageFor(entry) === "create").slice(0, 2);
            for (const entry of games.concat(drawing)) panel.toggle(entry.id, true);
            find(content, "kidsNameField").text = "Leo";
            find(content, "kidsDone").clicked();
            compare(kids.overlay, "");
            compare(kids.config.name, "Leo");
            compare(kids.config.apps.length, games.length + drawing.length);
            compare(find(content, "kidsGreeting").text, "Hi Leo!");
            compare(kids.itemsByPage.create[0].key, "paint", "Paint is always on Create");
            shot("home");

            // My apps is the first card: up to five apps, then All apps.
            step = "My apps is the first card: up to five apps, then All apps.";
            const cards = find(content, "kidsHomeCards");
            compare(cards.model[0].type, "apps");
            const shown = Math.min(5, kids.appItems.length);
            for (let index = 0; index < shown; index++) verify(find(content, "kidsMyApp-" + index), "app " + index);
            verify(!find(content, "kidsMyApp-" + (shown + 1)), "no more than five apps and All apps");
            // Keys move inside the grid before moving on to the next card.
            const myApps = find(content, "kidsMyApps");
            kids.input("right");
            compare(cards.currentIndex, 0);
            compare(myApps.currentIndex, 1);
            compare(kids.lastSaid, kids.appItems[1].name, "the focused app's name is read out");
            kids.input("down");
            compare(myApps.currentIndex, 4);
            compare(kids.zone, "content");
            kids.input("up");
            kids.input("left");
            compare(myApps.currentIndex, 0);
            // Clicking All apps opens a card over Home with every allowed
            // app, and chips by page (once setup has faded away).
            tryVerify(() => !panel.visible && !cards.moving && cards.currentItem.opacity === 1, 3000);
            mouseClick(find(content, "kidsMyApp-" + shown));
            compare(kids.overlay, "apps");
            compare(kids.lastSaid, "My apps");
            compare(kids.page, 0, "still on Home, under the card");
            const allGrid = find(content, "kidsGrid-apps");
            tryVerify(() => allGrid.count === kids.appItems.length, 2000, "All apps lists every allowed app");
            tryVerify(() => find(content, "kidsChips-apps").visible, 2000, "chips for Play and Create");
            shot("all-apps");
            kids.input("back");
            compare(kids.overlay, "");
            tryVerify(() => !find(content, "kidsAllApps").visible, 2000);
            mouseClick(find(content, "kidsMyApp-" + shown));
            compare(kids.overlay, "apps");
            tryVerify(() => find(content, "kidsAllApps").opacity === 1, 2000);
            mouseClick(find(content, "kidsAllAppsClose"));
            compare(kids.overlay, "");

            // Cards: right moves along, and a joke flips to its answer.
            step = "Cards: right moves along, and a joke flips to its answer.";
            let joke = -1;
            for (let index = 0; index < cards.count; index++) if (cards.model[index].type === "joke") joke = index;
            verify(joke >= 0, "a joke of the day");
            while (cards.currentIndex < joke) kids.input("right");
            kids.input("activate");
            tryVerify(() => cards.currentItem.answered, 2000, "the joke turns over");
            compare(kids.lastSaid, cards.model[joke].joke[1], "and the answer is read out");

            // Down reaches the nav bar; along it changes page; up goes back in.
            step = "Down reaches the nav bar; along it changes page; up goes back in.";
            kids.input("down");
            compare(kids.zone, "nav");
            kids.input("right");
            compare(kids.page, 1);
            compare(kids.lastSaid, "Play");
            kids.input("up");
            compare(kids.zone, "content");
            const playGrid = find(content, "kidsGrid-play");
            compare(playGrid.count, games.length);
            if (games.length > 1) { kids.input("right"); compare(playGrid.currentIndex, 1); kids.input("left"); }
            shot("play");

            // Shoulder buttons jump pages; Create opens Paint first.
            step = "Shoulder buttons jump pages; Create opens Paint first.";
            kids.input("next"); kids.input("next"); kids.input("next");
            compare(kids.page, 4);
            shot("create");
            kids.input("activate");
            compare(kids.overlay, "paint");
            const paint = find(content, "kidsPaint");
            kids.input("right");
            compare(paint.colorIndex, 1);
            // Clicking a swatch picks it, once Paint has faded in.
            tryVerify(() => paint.opacity === 1, 2000);
            mouseClick(find(content, "kidsSwatch-4"));
            compare(paint.colorIndex, 4);
            paint.strokes = [{color: "#FF9F3C", width: 18, points: [200, 200, 320, 260, 420, 220, 520, 300]},
                             {color: "#3C7BFF", width: 36, points: [300, 400, 500, 380, 700, 420]}];
            find(content, "kidsPaintCanvas").redraw();
            shot("paint");
            paint.dirty = false;  // no picture saved into ~/Pictures by the test
            kids.input("back");
            compare(kids.overlay, "");

            // Past the last page is the lock; a wrong sum doesn't open it.
            step = "Past the last page is the lock; a wrong sum doesn't open it.";
            kids.input("down");
            kids.input("right");
            compare(kids.zone, "parent");
            kids.input("activate");
            compare(kids.overlay, "gate");
            const gate = find(content, "kidsGate");
            gate.digit(1);
            gate.press("check");
            verify(gate.wrong);
            compare(kids.overlay, "gate");
            gate.ask();
            shot("gate");
            // Clicking keys types them, and doesn't close the gate.
            step = "Clicking keys types them, and doesn't close the gate.";
            tryVerify(() => gate.opacity === 1, 2000);
            for (const digit of String(gate.first * gate.second)) mouseClick(find(content, "kidsKey-" + digit));
            compare(kids.overlay, "gate");
            compare(gate.typed, String(gate.first * gate.second));
            mouseClick(find(content, "kidsKey-check"));
            compare(kids.overlay, "parent");
            kids.input("back");
            compare(kids.overlay, "");

            // B steps back from the lock to the nav bar, then goes home.
            step = "B steps back from the lock to the nav bar, then goes home.";
            kids.input("back");
            compare(kids.zone, "nav");
            kids.input("back");
            compare(kids.page, 0);
            // Videos from the folder fill Watch and play inside Kids Space
            // (uses the local test clip in assets/video when it is there).
            step = "Videos from the folder fill Watch and play inside Kids Space";
            const clips = decodeURIComponent(Qt.resolvedUrl("assets/video").toString().replace(/^file:\/\//, ""));
            kids.update({videoFolder: clips});
            kids.rescan();
            if (videosFound()) {
                shot("home-watch");
                kids.goTo(3);
                kids.zone = "content";
                shot("watch");
                kids.input("activate");
                compare(kids.overlay, "video");
                wait(2500);
                shot("video");
                kids.input("back");
                compare(kids.overlay, "");
            }
            console.log("KIDS_SPACE_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("KIDS_SPACE_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
