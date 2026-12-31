import QtQuick
import QtTest
import Quickshell
import "modules/kids" as Kids

// A book from the Read page opens in Kids Space's own reader: its pages and
// words come from scripts/kids-book, Read to me lights up each word as it's
// said, practice turns words green as they're heard and sounds out a stuck
// word, the word card opens on a tap, and keys turn pages and close the
// book. Listening is fed here by hand, as the helper would. Set
// KIDS_CAPTURE to a folder to save a screenshot of each screen.
ShellRoot {
    Kids.KidsSpace { id: kids }
    function find(item, name) { if (item.objectName === name) return item; for (const child of item.children ?? []) { const found = find(child, name); if (found) return found; } return null; }
    TestCase {
        id: test; when: false
        property int step: 0
        function shot(name) {
            const folder = Quickshell.env("KIDS_CAPTURE");
            if (!folder) return;
            wait(900);
            find(kids.window.contentItem, "kidsStage").grabToImage(result => result.saveToFile(folder + "/" + name + ".png"));
            wait(300);
        }
        function check() {
            const content = kids.window.contentItem;
            step = 1;
            tryVerify(() => !kids.loading, 8000, "the loading screen goes");
            step = 2;
            tryVerify(() => kids.books.length === 1, 3000, "the book is found");
            const reader = find(content, "kidsBook");

            // Opening a book shows its first page, with the words on it.
            kids.goTo(2);
            kids.open(kids.books[0]);
            step = 3;
            compare(kids.overlay, "book");
            step = 4;
            tryVerify(() => reader.opened && reader.pageCount === 2, 10000, "the book opens");
            step = 5;
            tryVerify(() => reader.words.length === 11, 15000, "the first page's words arrive");
            step = 6;
            compare(reader.words[0].t, "That");
            step = 7;
            compare(reader.words[7].syl.join("|"), "swim|ming");
            step = 8;
            verify(reader.words[0].x > 0 && reader.words[0].w > 0, "words have boxes on the page");
            step = 9;
            compare(reader.words[10].s, 1, "two sentences");
            step = 10;
            tryVerify(() => reader.speechEngine !== "", 5000, "the helper is ready");
            shot("book-page");

            // Read to me goes through the words in order, and on to the next page.
            reader.setMode("aloud");
            step = 11;
            tryVerify(() => reader.spoken === 0, 4000, "the first word lights up");
            step = 12;
            tryVerify(() => reader.spoken >= 3, 4000, "and moves along");
            shot("book-aloud");
            // Longer words go a syllable at a time: swim, then ming.
            tryVerify(() => reader.spoken === 7 && reader.spokenSyllable === 0, 8000, "the first syllable of swimming");
            tryVerify(() => reader.spoken === 7 && reader.spokenSyllable === 1, 3000, "then the second");
            step = 13;
            tryVerify(() => reader.current === 1, 15000, "the next page follows");
            reader.setMode("aloud");
            step = 14;
            compare(reader.mode, "", "pressing it again stops");
            kids.input("prev");
            step = 15;
            compare(reader.current, 0);

            // Practice: heard words turn green, a stuck word is sounded out,
            // and a finished page cheers and turns.
            reader.setMode("practice");
            step = 16;
            tryVerify(() => reader.target === 0, 5000, "the first word is waiting");
            reader.received({event: "read", index: 0});
            reader.received({event: "read", index: 1});
            step = 17;
            compare(reader.marks[0], "read");
            step = 18;
            compare(reader.target, 2);
            reader.received({event: "missed", index: 2});
            reader.received({event: "read", index: 3});
            step = 19;
            compare(reader.marks[2], "missed");
            step = 20;
            compare(reader.target, 4);
            reader.received({event: "tried", index: 4});
            step = 21;
            compare(reader.hint, 4, "a stuck word is sounded out");
            shot("book-practice");
            for (let index = 4; index < 11; index++) reader.received({event: "read", index: index});
            step = 22;
            verify(reader.pageDone, "the page is done");
            step = 23;
            compare(reader.hint, -1);
            step = 24;
            tryVerify(() => reader.current === 1, 6000, "on to the next page");
            reader.setMode("practice");

            // Tapping a word opens its card; back puts it away, then closes the book.
            kids.input("prev");
            step = 25;
            tryVerify(() => reader.words.length === 11, 3000);
            reader.selectWord(7);
            step = 26;
            compare(reader.selected, 7);
            tryVerify(() => find(content, "kidsBookWordCard").opacity === 1, 2000, "the word card opens");
            shot("book-word");
            kids.input("back");
            step = 27;
            compare(reader.selected, -1);
            step = 28;
            compare(kids.overlay, "book");
            // Keys move along the bottom and turn pages at the ends.
            step = 29;
            compare(reader.focusIndex, 4);
            kids.input("left");
            compare(reader.focusIndex, 3);
            // Syllables shows every word's breakdown, and is kept for next time.
            kids.input("activate");
            verify(reader.breakdown, "the breakdown is on");
            compare(kids.config.syllables, true);
            reader.setMode("aloud");
            tryVerify(() => reader.spoken === 7 && reader.spokenSyllable === 1, 10000, "read aloud with the breakdown on");
            shot("book-syllables");
            reader.setMode("aloud");
            kids.input("activate");
            verify(!reader.breakdown);
            // Right from the last stop turns the page.
            kids.input("right");
            kids.input("right");
            compare(reader.current, 1);
            kids.input("back");
            step = 32;
            compare(kids.overlay, "");
            step = 33;
            tryVerify(() => kids.config.bookPages[kids.books[0].path] === 1, 2000, "where the child got to is kept");
            console.log("KIDS_BOOK_RUNTIME_PASS");
        }
    }
    Timer { running: true; interval: 500; onTriggered: { try { test.check(); } catch (error) { console.log("KIDS_BOOK_RUNTIME_FAIL", test.step, error, error.stack); } finally { Qt.quit(); } } }
}
